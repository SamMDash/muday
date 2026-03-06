import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/auth/services/auth_service.dart';

/// Reusable authentication action buttons that adapt based on user state:
/// - NOT logged in: Shows "Login" and "Join" buttons side by side
/// - Logged in but not paid: Shows single "Become a Member" button
class AuthActionButtons extends ConsumerWidget {
  final VoidCallback? onComplete;
  final bool fullWidth;

  const AuthActionButtons({
    super.key,
    this.onComplete,
    this.fullWidth = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authServiceProvider);
    final isLoggedIn = authState.user != null;
    final isPendingPayment = authState.pendingRegistrationFee;

    // Case 1: User is logged in but hasn't paid - show single "Become a Member" button
    if (isLoggedIn && isPendingPayment) {
      return SizedBox(
        width: fullWidth ? double.infinity : null,
        child: FilledButton(
          onPressed: () {
            onComplete?.call();
            context.push('/registration-fee');
          },
          style: FilledButton.styleFrom(
            backgroundColor: AppDesignSystem.warmBrown,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
            ),
          ),
          child: const Text(
            'Become a Member - \$10/Year',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
        ),
      );
    }

    // Case 2: User is NOT logged in - show "Login" and "Join" buttons
    if (!isLoggedIn) {
      return Row(
        children: [
          // Login button
          Expanded(
            child: OutlinedButton(
              onPressed: () {
                onComplete?.call();
                context.push('/login');
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppDesignSystem.warmBrown,
                side: BorderSide(
                  color: AppDesignSystem.warmBrown,
                  width: 2,
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
                ),
              ),
              child: const Text(
                'Login',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Join button
          Expanded(
            child: FilledButton(
              onPressed: () {
                onComplete?.call();
                context.push('/register');
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppDesignSystem.warmBrown,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
                ),
              ),
              child: const Text(
                'Join',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      );
    }

    // Case 3: User is fully subscribed - don't show any button
    return const SizedBox.shrink();
  }
}
