import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zemen/shared/services/logger_service.dart';
import '../../constants/home_screen_constants.dart';

/// ScrollToTopButton displays a floating button to scroll to the top.
/// Uses LoggerService for error handling.
class ScrollToTopButton extends StatefulWidget {
  final bool isVisible;
  final VoidCallback onPressed;

  const ScrollToTopButton({
    super.key,
    required this.isVisible,
    required this.onPressed,
  });

  @override
  State<ScrollToTopButton> createState() => _ScrollToTopButtonState();
}

class _ScrollToTopButtonState extends State<ScrollToTopButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _rotateAnimation;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.elasticOut),
    );

    _rotateAnimation = Tween<double>(begin: 0.5, end: 0.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );

    if (widget.isVisible) {
      _animationController.forward();
    }
  }

  @override
  void didUpdateWidget(ScrollToTopButton oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.isVisible != oldWidget.isVisible) {
      if (widget.isVisible) {
        _animationController.forward();
      } else {
        _animationController.reverse();
      }
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _handleTap() {
    try {
      HapticFeedback.mediumImpact();
      widget.onPressed();
    } catch (e, stack) {
      LoggerService.logError(
        'ScrollToTopButton: Error on scroll to top',
        error: e,
        stackTrace: stack,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);

    return Positioned(
      bottom: HomeScreenConstants.scrollToTopButtonBottom,
      right: HomeScreenConstants.scrollToTopButtonRight,
      child: AnimatedBuilder(
        animation: _animationController,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Transform.rotate(
              angle: _rotateAnimation.value * 3.14159,
              child: MouseRegion(
                onEnter: (_) => setState(() => _isHovered = true),
                onExit: (_) => setState(() => _isHovered = false),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color:
                        _isHovered
                            ? Colors.black
                            : Colors.black.withValues(alpha: 0.8),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color:
                            _isHovered
                                ? Colors.black.withValues(alpha: 0.3)
                                : Colors.black.withValues(alpha: 0.2),
                        blurRadius: _isHovered ? 12 : 8,
                        spreadRadius: _isHovered ? 1 : 0,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _handleTap,
                      customBorder: const CircleBorder(),
                      splashColor: Colors.white.withValues(alpha: 0.3),
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          child: Icon(
                            Icons.keyboard_arrow_up_rounded,
                            color: Colors.white,
                            size: _isHovered ? 28 : 24,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
