import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/shared/widgets/auth_action_buttons.dart';

class LoginPromotionalSheet extends ConsumerWidget {
  const LoginPromotionalSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        color: AppDesignSystem.warmCream,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(20.0),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppDesignSystem.warmBrown.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),

          // Premium Icon
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppDesignSystem.warmGold.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.workspace_premium,
              size: 40,
              color: AppDesignSystem.warmGold,
            ),
          ),
          const SizedBox(height: 16),

          // Title
          Text(
            "We're glad you like it!",
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppDesignSystem.warmBrown,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),

          // Subtitle
          Text(
            'Join our community of authentic Ethiopian product lovers and unlock exclusive member benefits.',
            style: TextStyle(
              fontSize: 14,
              color: AppDesignSystem.onSurfaceVariant,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),

          // Primary action button(s)
          AuthActionButtons(
            onComplete: () => Navigator.of(context).pop(),
          ),
          const SizedBox(height: 16),

          // Decorative Ethiopian Pattern
          _buildPattern(),

          // Extra padding for safe area
          SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
        ],
      ),
    );
  }

  /// Builds decorative Ethiopian-inspired geometric pattern
  Widget _buildPattern() {
    return Column(
      children: [
        Container(
          height: 2,
          color: AppDesignSystem.warmGold,
        ),
        Container(
          height: 12,
          color: AppDesignSystem.warmGoldLight.withValues(alpha: 0.4),
          child: Row(
            children: List.generate(
              10,
              (index) => Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: index % 2 == 0
                        ? AppDesignSystem.warmGold
                        : AppDesignSystem.warmOcher,
                    border: Border.symmetric(
                      vertical: BorderSide(
                        color: Colors.white,
                        width: 0.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Container(
          height: 2,
          color: AppDesignSystem.warmGold,
        ),
      ],
    );
  }

  /// Shows the login promotional bottom sheet
  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const LoginPromotionalSheet(),
    );
  }
}
