import 'package:flutter/material.dart';

class StickyHeaderComponent extends StatelessWidget {
  final bool isVisible;
  final Widget child;
  final double? top;
  final bool useElevation;

  const StickyHeaderComponent({
    super.key,
    required this.isVisible,
    required this.child,
    this.top,
    this.useElevation = false,
  });

  @override
  Widget build(BuildContext context) {
    // If not visible, return empty widget without any dimensions
    if (!isVisible) {
      return const SizedBox.shrink();
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: useElevation
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: child,
    );
  }
}
