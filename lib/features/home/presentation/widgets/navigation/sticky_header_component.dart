import 'package:flutter/material.dart';

class StickyHeaderComponent extends StatelessWidget {
  final bool isVisible;
  final Widget child;
  final double? top;
  final bool useElevation;
  final Color backgroundColor;
  final Duration animationDuration;

  const StickyHeaderComponent({
    super.key,
    required this.isVisible,
    required this.child,
    this.top,
    this.useElevation = false,
    this.backgroundColor = Colors.white,
    this.animationDuration = const Duration(milliseconds: 220),
  });

  @override
  Widget build(BuildContext context) {
    // If not visible, return empty widget without any dimensions
    // Use AnimatedOpacity + AnimatedContainer for smooth transitions and
    // subtle elevation animation. Wrap in SafeArea to respect notches.
    return SafeArea(
      top: top == null || top! <= 0,
      child: AnimatedOpacity(
        duration: animationDuration,
        opacity: isVisible ? 1.0 : 0.0,
        curve: Curves.easeInOut,
        child: AnimatedContainer(
          duration: animationDuration,
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            color: backgroundColor,
            boxShadow:
                useElevation
                    ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ]
                    : null,
          ),
          padding: EdgeInsets.only(top: top ?? 0),
          child: Semantics(
            container: true,
            header: true,
            label: 'Sticky navigation header',
            child: child,
          ),
        ),
      ),
    );
  }
}
