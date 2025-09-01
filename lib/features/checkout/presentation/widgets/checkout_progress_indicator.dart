import 'package:flutter/material.dart';

enum CheckoutStep {
  cart,
  shipping,
  payment,
  review,
  confirmation,
}

class CheckoutProgressIndicator extends StatelessWidget {
  final CheckoutStep currentStep;
  final bool isCompact;

  const CheckoutProgressIndicator({
    super.key,
    required this.currentStep,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    final steps = CheckoutStep.values;
    final currentIndex = steps.indexOf(currentStep);
    
    if (isCompact) {
      return _buildCompactProgress(context, currentIndex, steps.length);
    }
    
    return _buildFullProgress(context, currentIndex, steps);
  }

  Widget _buildCompactProgress(BuildContext context, int currentIndex, int totalSteps) {
    final progress = (currentIndex + 1) / totalSteps;
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Colors.grey[200]!, width: 1),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Step ${currentIndex + 1} of $totalSteps',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[600],
                ),
              ),
              Text(
                _getStepTitle(currentStep),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: progress,
            backgroundColor: Colors.grey[200],
            valueColor: AlwaysStoppedAnimation<Color>(theme.primaryColor),
            minHeight: 4,
          ),
        ],
      ),
    );
  }

  Widget _buildFullProgress(BuildContext context, int currentIndex, List<CheckoutStep> steps) {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Colors.grey[200]!, width: 1),
        ),
      ),
      child: Row(
        children: List.generate(steps.length, (index) {
          final step = steps[index];
          final isCompleted = index < currentIndex;
          final isCurrent = index == currentIndex;
          final isUpcoming = index > currentIndex;
          
          return Expanded(
            child: Row(
              children: [
                _buildStepCircle(
                  context,
                  step,
                  isCompleted: isCompleted,
                  isCurrent: isCurrent,
                  isUpcoming: isUpcoming,
                ),
                if (index < steps.length - 1) 
                  Expanded(
                    child: _buildConnector(
                      context,
                      isCompleted: isCompleted,
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildStepCircle(
    BuildContext context,
    CheckoutStep step, {
    required bool isCompleted,
    required bool isCurrent,
    required bool isUpcoming,
  }) {
    final theme = Theme.of(context);
    Color backgroundColor;
    Color iconColor;
    Widget icon;

    if (isCompleted) {
      backgroundColor = theme.primaryColor;
      iconColor = Colors.white;
      icon = const Icon(Icons.check, size: 16, color: Colors.white);
    } else if (isCurrent) {
      backgroundColor = theme.primaryColor;
      iconColor = Colors.white;
      icon = Icon(_getStepIcon(step), size: 16, color: Colors.white);
    } else {
      backgroundColor = Colors.grey[200]!;
      iconColor = Colors.grey[400]!;
      icon = Icon(_getStepIcon(step), size: 16, color: iconColor);
    }

    return Column(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: backgroundColor,
            shape: BoxShape.circle,
            border: isCurrent 
                ? Border.all(color: theme.primaryColor.withValues(alpha: 0.3), width: 3)
                : null,
          ),
          child: icon,
        ),
        const SizedBox(height: 8),
        Text(
          _getStepTitle(step),
          style: TextStyle(
            fontSize: 12,
            fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400,
            color: isCurrent ? theme.primaryColor : Colors.grey[600],
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildConnector(BuildContext context, {required bool isCompleted}) {
    final theme = Theme.of(context);
    
    return Container(
      height: 2,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: isCompleted ? theme.primaryColor : Colors.grey[300],
        borderRadius: BorderRadius.circular(1),
      ),
    );
  }

  IconData _getStepIcon(CheckoutStep step) {
    switch (step) {
      case CheckoutStep.cart:
        return Icons.shopping_cart_outlined;
      case CheckoutStep.shipping:
        return Icons.local_shipping_outlined;
      case CheckoutStep.payment:
        return Icons.payment_outlined;
      case CheckoutStep.review:
        return Icons.rate_review_outlined;
      case CheckoutStep.confirmation:
        return Icons.check_circle_outline;
    }
  }

  String _getStepTitle(CheckoutStep step) {
    switch (step) {
      case CheckoutStep.cart:
        return 'Cart';
      case CheckoutStep.shipping:
        return 'Shipping';
      case CheckoutStep.payment:
        return 'Payment';
      case CheckoutStep.review:
        return 'Review';
      case CheckoutStep.confirmation:
        return 'Complete';
    }
  }
}

/// Animated progress indicator that shows completion with animation
class AnimatedCheckoutProgress extends StatefulWidget {
  final CheckoutStep currentStep;
  final Duration animationDuration;

  const AnimatedCheckoutProgress({
    super.key,
    required this.currentStep,
    this.animationDuration = const Duration(milliseconds: 600),
  });

  @override
  State<AnimatedCheckoutProgress> createState() => _AnimatedCheckoutProgressState();
}

class _AnimatedCheckoutProgressState extends State<AnimatedCheckoutProgress>
    with TickerProviderStateMixin {
  late List<AnimationController> _controllers;
  late List<Animation<double>> _animations;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _startAnimations();
  }

  @override
  void didUpdateWidget(AnimatedCheckoutProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentStep != widget.currentStep) {
      _startAnimations();
    }
  }

  void _setupAnimations() {
    final stepCount = CheckoutStep.values.length;
    _controllers = List.generate(
      stepCount,
      (index) => AnimationController(
        duration: widget.animationDuration,
        vsync: this,
      ),
    );

    _animations = _controllers.map((controller) =>
        Tween<double>(begin: 0.0, end: 1.0).animate(
          CurvedAnimation(parent: controller, curve: Curves.easeInOut),
        ),
    ).toList();
  }

  void _startAnimations() {
    final currentIndex = CheckoutStep.values.indexOf(widget.currentStep);
    
    for (int i = 0; i <= currentIndex; i++) {
      Future.delayed(Duration(milliseconds: i * 200), () {
        if (mounted) {
          _controllers[i].forward();
        }
      });
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final steps = CheckoutStep.values;
    final currentIndex = steps.indexOf(widget.currentStep);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: List.generate(steps.length, (index) {
          final step = steps[index];
          final isCompleted = index < currentIndex;
          final isCurrent = index == currentIndex;
          
          return Expanded(
            child: Row(
              children: [
                AnimatedBuilder(
                  animation: _animations[index],
                  builder: (context, child) {
                    return Transform.scale(
                      scale: 0.8 + (0.2 * _animations[index].value),
                      child: _buildAnimatedStepCircle(
                        context,
                        step,
                        isCompleted: isCompleted,
                        isCurrent: isCurrent,
                        progress: _animations[index].value,
                      ),
                    );
                  },
                ),
                if (index < steps.length - 1)
                  Expanded(
                    child: AnimatedBuilder(
                      animation: _animations[index],
                      builder: (context, child) {
                        return Container(
                          height: 2,
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: Color.lerp(
                              Colors.grey[300],
                              theme.primaryColor,
                              isCompleted ? 1.0 : _animations[index].value,
                            ),
                            borderRadius: BorderRadius.circular(1),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildAnimatedStepCircle(
    BuildContext context,
    CheckoutStep step, {
    required bool isCompleted,
    required bool isCurrent,
    required double progress,
  }) {
    final theme = Theme.of(context);
    final backgroundColor = isCompleted || isCurrent
        ? Color.lerp(Colors.grey[200], theme.primaryColor, progress)
        : Colors.grey[200];
    final iconColor = (isCompleted || isCurrent) && progress > 0.5
        ? Colors.white
        : Colors.grey[400];

    return Column(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: backgroundColor,
            shape: BoxShape.circle,
            border: isCurrent
                ? Border.all(
                    color: theme.primaryColor.withValues(alpha: 0.3 * progress),
                    width: 3,
                  )
                : null,
          ),
          child: isCompleted && progress == 1.0
              ? const Icon(Icons.check, size: 16, color: Colors.white)
              : Icon(
                  _getStepIcon(step),
                  size: 16,
                  color: iconColor,
                ),
        ),
        const SizedBox(height: 8),
        Text(
          _getStepTitle(step),
          style: TextStyle(
            fontSize: 12,
            fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400,
            color: isCurrent
                ? Color.lerp(Colors.grey[600], theme.primaryColor, progress)
                : Colors.grey[600],
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  IconData _getStepIcon(CheckoutStep step) {
    switch (step) {
      case CheckoutStep.cart:
        return Icons.shopping_cart_outlined;
      case CheckoutStep.shipping:
        return Icons.local_shipping_outlined;
      case CheckoutStep.payment:
        return Icons.payment_outlined;
      case CheckoutStep.review:
        return Icons.rate_review_outlined;
      case CheckoutStep.confirmation:
        return Icons.check_circle_outline;
    }
  }

  String _getStepTitle(CheckoutStep step) {
    switch (step) {
      case CheckoutStep.cart:
        return 'Cart';
      case CheckoutStep.shipping:
        return 'Shipping';
      case CheckoutStep.payment:
        return 'Payment';
      case CheckoutStep.review:
        return 'Review';
      case CheckoutStep.confirmation:
        return 'Complete';
    }
  }
}