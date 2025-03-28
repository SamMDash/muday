import 'package:flutter/material.dart';

/// Animation utilities to create consistent animations throughout the app
class AnimationUtils {
  /// Standard durations for animations
  static const Duration fast = Duration(milliseconds: 200);
  static const Duration normal = Duration(milliseconds: 300);
  static const Duration slow = Duration(milliseconds: 500);

  /// Standard curves for animations
  static const Curve defaultCurve = Curves.easeInOut;
  static const Curve bounceCurve = Curves.elasticOut;
  static const Curve sharpCurve = Curves.easeInOutCubic;
  
  /// Creates a fade transition for widgets
  static Widget fadeTransition({
    required Widget child, 
    required Animation<double> animation,
  }) {
    return FadeTransition(
      opacity: animation,
      child: child,
    );
  }

  /// Creates a slide transition for widgets
  static Widget slideTransition({
    required Widget child, 
    required Animation<double> animation,
    SlideDirection direction = SlideDirection.fromBottom,
  }) {
    late final Tween<Offset> offsetTween;
    
    switch (direction) {
      case SlideDirection.fromBottom:
        offsetTween = Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero);
        break;
      case SlideDirection.fromTop:
        offsetTween = Tween<Offset>(begin: const Offset(0, -1), end: Offset.zero);
        break;
      case SlideDirection.fromLeft:
        offsetTween = Tween<Offset>(begin: const Offset(-1, 0), end: Offset.zero);
        break;
      case SlideDirection.fromRight:
        offsetTween = Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero);
        break;
    }

    return SlideTransition(
      position: offsetTween.animate(
        CurvedAnimation(parent: animation, curve: defaultCurve)
      ),
      child: child,
    );
  }
  
  /// Creates a scale transition for widgets
  static Widget scaleTransition({
    required Widget child, 
    required Animation<double> animation,
    Alignment alignment = Alignment.center,
  }) {
    return ScaleTransition(
      scale: animation,
      alignment: alignment,
      child: child,
    );
  }
  
  /// Creates a combined fade and slide transition
  static Widget fadeSlideTransition({
    required Widget child, 
    required Animation<double> animation,
    SlideDirection direction = SlideDirection.fromBottom,
  }) {
    return fadeTransition(
      animation: animation,
      child: slideTransition(
        animation: animation,
        direction: direction,
        child: child,
      ),
    );
  }
  
  /// Creates a hero-like transition between screens
  static Widget heroTransition({
    required Widget child,
    required String tag,
  }) {
    return Hero(
      tag: tag,
      child: Material(
        color: Colors.transparent,
        child: child,
      ),
    );
  }
}

/// Direction for slide animations
enum SlideDirection {
  fromBottom,
  fromTop,
  fromLeft,
  fromRight,
}

/// Widget that animates its child when it first appears
class AnimateOnLoad extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final Duration delay;
  final Curve curve;
  final AnimationType animationType;

  const AnimateOnLoad({
    Key? key,
    required this.child,
    this.duration = const Duration(milliseconds: 300),
    this.delay = Duration.zero,
    this.curve = Curves.easeInOut,
    this.animationType = AnimationType.fadeIn,
  }) : super(key: key);
  
  @override
  _AnimateOnLoadState createState() => _AnimateOnLoadState();
}

class _AnimateOnLoadState extends State<AnimateOnLoad> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    
    _animation = CurvedAnimation(
      parent: _controller,
      curve: widget.curve,
    );
    
    Future.delayed(widget.delay, () {
      if (mounted) {
        _controller.forward();
      }
    });
  }
  
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    switch (widget.animationType) {
      case AnimationType.fadeIn:
        return AnimationUtils.fadeTransition(
          animation: _animation,
          child: widget.child,
        );
      case AnimationType.slideInBottom:
        return AnimationUtils.fadeSlideTransition(
          animation: _animation,
          direction: SlideDirection.fromBottom,
          child: widget.child,
        );
      case AnimationType.slideInLeft:
        return AnimationUtils.fadeSlideTransition(
          animation: _animation,
          direction: SlideDirection.fromLeft,
          child: widget.child,
        );
      case AnimationType.slideInRight:
        return AnimationUtils.fadeSlideTransition(
          animation: _animation,
          direction: SlideDirection.fromRight,
          child: widget.child,
        );
      case AnimationType.slideInTop:
        return AnimationUtils.fadeSlideTransition(
          animation: _animation,
          direction: SlideDirection.fromTop,
          child: widget.child,
        );
      case AnimationType.scaleIn:
        return AnimationUtils.scaleTransition(
          animation: _animation,
          child: widget.child,
        );
    }
  }
}

/// Types of animations for the AnimateOnLoad widget
enum AnimationType {
  fadeIn,
  slideInBottom,
  slideInTop,
  slideInLeft,
  slideInRight,
  scaleIn,
}

/// Widget for staggered list animations
class StaggeredList extends StatelessWidget {
  final List<Widget> children;
  final Duration itemDelay;
  final Duration itemDuration;
  final AnimationType animationType;
  final Curve curve;
  final bool enabled;
  final ScrollPhysics? physics;
  final EdgeInsets? padding;
  final bool shrinkWrap;

  const StaggeredList({
    Key? key,
    required this.children,
    this.itemDelay = const Duration(milliseconds: 50),
    this.itemDuration = const Duration(milliseconds: 300),
    this.animationType = AnimationType.slideInBottom,
    this.curve = Curves.easeInOut,
    this.enabled = true,
    this.physics,
    this.padding,
    this.shrinkWrap = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (!enabled) {
      return ListView(
        physics: physics,
        padding: padding,
        shrinkWrap: shrinkWrap,
        children: children,
      );
    }
    
    return ListView(
      physics: physics,
      padding: padding,
      shrinkWrap: shrinkWrap,
      children: [
        for (int i = 0; i < children.length; i++)
          AnimateOnLoad(
            delay: Duration(milliseconds: i * itemDelay.inMilliseconds),
            duration: itemDuration,
            animationType: animationType,
            curve: curve,
            child: children[i],
          ),
      ],
    );
  }
}

/// Widget for staggered grid animations
class StaggeredGrid extends StatelessWidget {
  final List<Widget> children;
  final Duration itemDelay;
  final Duration itemDuration;
  final AnimationType animationType;
  final Curve curve;
  final bool enabled;
  final int crossAxisCount;
  final double childAspectRatio;
  final double crossAxisSpacing;
  final double mainAxisSpacing;
  final EdgeInsets? padding;
  final bool shrinkWrap;
  final ScrollPhysics? physics;

  const StaggeredGrid({
    Key? key,
    required this.children,
    this.itemDelay = const Duration(milliseconds: 50),
    this.itemDuration = const Duration(milliseconds: 300),
    this.animationType = AnimationType.fadeIn,
    this.curve = Curves.easeInOut,
    this.enabled = true,
    required this.crossAxisCount,
    this.childAspectRatio = 1.0,
    this.crossAxisSpacing = 10,
    this.mainAxisSpacing = 10,
    this.padding,
    this.shrinkWrap = false,
    this.physics,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (!enabled) {
      return GridView.count(
        crossAxisCount: crossAxisCount,
        childAspectRatio: childAspectRatio,
        crossAxisSpacing: crossAxisSpacing,
        mainAxisSpacing: mainAxisSpacing,
        padding: padding,
        shrinkWrap: shrinkWrap,
        physics: physics,
        children: children,
      );
    }
    
    return GridView.count(
      crossAxisCount: crossAxisCount,
      childAspectRatio: childAspectRatio,
      crossAxisSpacing: crossAxisSpacing,
      mainAxisSpacing: mainAxisSpacing,
      padding: padding,
      shrinkWrap: shrinkWrap,
      physics: physics,
      children: [
        for (int i = 0; i < children.length; i++)
          AnimateOnLoad(
            delay: Duration(milliseconds: i * itemDelay.inMilliseconds),
            duration: itemDuration,
            animationType: animationType,
            curve: curve,
            child: children[i],
          ),
      ],
    );
  }
}

/// Page route for custom page transitions
class CustomPageRoute<T> extends PageRouteBuilder<T> {
  final Widget child;
  final PageTransitionType transitionType;
  final Duration duration;
  final Curve curve;

  CustomPageRoute({
    required this.child,
    this.transitionType = PageTransitionType.fade,
    this.duration = const Duration(milliseconds: 300),
    this.curve = Curves.easeInOut,
    RouteSettings? settings,
  }) : super(
          pageBuilder: (context, animation, secondaryAnimation) => child,
          transitionDuration: duration,
          reverseTransitionDuration: duration,
          settings: settings,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curvedAnimation = CurvedAnimation(
              parent: animation,
              curve: curve,
            );

            switch (transitionType) {
              case PageTransitionType.fade:
                return FadeTransition(
                  opacity: curvedAnimation,
                  child: child,
                );
              case PageTransitionType.rightToLeft:
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(1, 0),
                    end: Offset.zero,
                  ).animate(curvedAnimation),
                  child: child,
                );
              case PageTransitionType.leftToRight:
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(-1, 0),
                    end: Offset.zero,
                  ).animate(curvedAnimation),
                  child: child,
                );
              case PageTransitionType.bottomToTop:
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 1),
                    end: Offset.zero,
                  ).animate(curvedAnimation),
                  child: child,
                );
              case PageTransitionType.topToBottom:
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, -1),
                    end: Offset.zero,
                  ).animate(curvedAnimation),
                  child: child,
                );
              case PageTransitionType.scale:
                return ScaleTransition(
                  scale: curvedAnimation,
                  child: child,
                );
              case PageTransitionType.rotation:
                return RotationTransition(
                  turns: curvedAnimation,
                  child: child,
                );
              case PageTransitionType.fadeAndScale:
                return FadeTransition(
                  opacity: curvedAnimation,
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.8, end: 1.0).animate(curvedAnimation),
                    child: child,
                  ),
                );
            }
          },
        );
}

/// Types of page transitions
enum PageTransitionType {
  fade,
  rightToLeft,
  leftToRight,
  bottomToTop,
  topToBottom,
  scale,
  rotation,
  fadeAndScale,
}

/// Navigation utilities
class NavigationUtils {
  /// Navigate to a new screen with animation
  static Future<T?> push<T>(
    BuildContext context,
    Widget screen, {
    PageTransitionType transitionType = PageTransitionType.rightToLeft,
    Duration duration = const Duration(milliseconds: 300),
    Curve curve = Curves.easeInOut,
  }) {
    return Navigator.of(context).push<T>(
      CustomPageRoute<T>(
        child: screen,
        transitionType: transitionType,
        duration: duration,
        curve: curve,
      ),
    );
  }

  /// Replace the current screen with a new screen with animation
  static Future<T?> pushReplacement<T, TO>(
    BuildContext context,
    Widget screen, {
    PageTransitionType transitionType = PageTransitionType.rightToLeft,
    Duration duration = const Duration(milliseconds: 300),
    Curve curve = Curves.easeInOut,
  }) {
    return Navigator.of(context).pushReplacement<T, TO>(
      CustomPageRoute<T>(
        child: screen,
        transitionType: transitionType,
        duration: duration,
        curve: curve,
      ),
    );
  }

  /// Remove all previous screens and push new screen
  static Future<T?> pushAndRemoveUntil<T>(
    BuildContext context,
    Widget screen, {
    bool Function(Route<dynamic>)? predicate,
    PageTransitionType transitionType = PageTransitionType.rightToLeft,
    Duration duration = const Duration(milliseconds: 300),
    Curve curve = Curves.easeInOut,
  }) {
    return Navigator.of(context).pushAndRemoveUntil<T>(
      CustomPageRoute<T>(
        child: screen,
        transitionType: transitionType,
        duration: duration,
        curve: curve,
      ),
      predicate ?? (route) => false,
    );
  }
}