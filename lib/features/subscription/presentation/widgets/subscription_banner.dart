import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/auth/services/auth_service.dart';

/// A reusable banner widget that prompts users to subscribe
/// Can be placed at the end of screens to encourage subscription
class SubscriptionBanner extends ConsumerWidget {
  final String? title;
  final String? message;
  final String? actionText;
  final VoidCallback? onActionPressed;
  final bool showLoginOption;
  final EdgeInsets? padding;
  final Color? backgroundColor;

  const SubscriptionBanner({
    super.key,
    this.title,
    this.message,
    this.actionText,
    this.onActionPressed,
    this.showLoginOption = true,
    this.padding,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authServiceProvider);
    final isLoggedInPendingPayment =
        authState.user != null && authState.pendingRegistrationFee;
    final shouldShowLoginOption = !isLoggedInPendingPayment && showLoginOption;
    final resolvedActionText =
        actionText ?? (isLoggedInPendingPayment ? 'Subscribe - \$10/Year' : 'Become a Member - \$10/Year');
    final resolvedAction =
        onActionPressed ??
        () => context.push(
          isLoggedInPendingPayment ? '/registration-fee' : '/register',
        );

    return Container(
      width: double.infinity,
      padding: padding ??
          EdgeInsets.all(AppDesignSystem.spaceLG),
      decoration: BoxDecoration(
        color: backgroundColor ?? AppDesignSystem.warmCream,
        border: Border.all(color: AppDesignSystem.warmBeigeLight),
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Premium Icon
          Container(
            padding: EdgeInsets.all(AppDesignSystem.spaceMD),
            decoration: BoxDecoration(
              color: AppDesignSystem.warmGold.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.workspace_premium,
              size: 48,
              color: AppDesignSystem.warmGold,
            ),
          ),
          
          SizedBox(height: AppDesignSystem.spaceMD),

          // Title
          Text(
            title ?? 'Unlock Full Access to Connect with Sellers',
            style: AppDesignSystem.headlineSmall.copyWith(
              fontWeight: FontWeight.bold,
              color: AppDesignSystem.warmBrown,
            ),
            textAlign: TextAlign.center,
          ),

          SizedBox(height: AppDesignSystem.spaceSM),

          // Message
          Text(
            message ?? 
                'Connect directly with verified Ethiopian sellers, access exclusive products, and get member-only benefits.',
            style: AppDesignSystem.bodyMedium.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),

          SizedBox(height: AppDesignSystem.spaceLG),

          // Actions
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (shouldShowLoginOption) ...[
                OutlinedButton(
                  onPressed: () => context.push('/login'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppDesignSystem.warmBrown,
                    side: BorderSide(color: AppDesignSystem.warmBrown, width: 2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: AppDesignSystem.spaceXL,
                      vertical: AppDesignSystem.spaceMD,
                    ),
                  ),
                  child: const Text(
                    'Login',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                SizedBox(height: AppDesignSystem.spaceMD),
              ],
              
              FilledButton(
                onPressed: resolvedAction,
                style: FilledButton.styleFrom(
                  backgroundColor: AppDesignSystem.warmBrown,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: AppDesignSystem.spaceXL,
                    vertical: AppDesignSystem.spaceMD,
                  ),
                ),
                child: Text(
                  resolvedActionText,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: AppDesignSystem.spaceLG),

          // Decorative Ethiopian Pattern Border
          _buildPattern(),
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
          margin: EdgeInsets.only(bottom: AppDesignSystem.spaceSM),
        ),
        Container(
          height: 16,
          color: AppDesignSystem.warmGoldLight.withValues(alpha: 0.3),
          child: Row(
            children: List.generate(
              12,
              (index) => Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: index % 2 == 0
                        ? AppDesignSystem.warmGold
                        : AppDesignSystem.warmOcher,
                    border: Border.symmetric(
                      vertical: BorderSide(
                        color: Colors.white,
                        width: 1,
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
          margin: EdgeInsets.only(top: AppDesignSystem.spaceSM),
        ),
      ],
    );
  }
}

/// A compact banner for bottom navigation or inline use
class SubscriptionPromptBar extends ConsumerWidget {
  final String? message;
  final bool showActions;

  const SubscriptionPromptBar({
    super.key,
    this.message,
    this.showActions = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authServiceProvider);
    final isLoggedInPendingPayment =
        authState.user != null && authState.pendingRegistrationFee;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppDesignSystem.spaceMD,
        vertical: AppDesignSystem.spaceSM,
      ),
      decoration: BoxDecoration(
        color: AppDesignSystem.warmCream,
        border: Border(
          top: BorderSide(color: AppDesignSystem.warmGold, width: 3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.lock_outline,
            size: 20,
            color: AppDesignSystem.warmBrown,
          ),
          SizedBox(width: AppDesignSystem.spaceSM),
          Expanded(
            child: Text(
              message ?? 'Preview mode • Become a Member to unlock full access',
              style: AppDesignSystem.bodyMedium.copyWith(
                color: AppDesignSystem.warmBrown,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (showActions) ...[
            if (!isLoggedInPendingPayment) ...[
              TextButton(
                onPressed: () => context.push('/login'),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppDesignSystem.spaceSM,
                  ),
                ),
                child: Text(
                  'Login',
                  style: AppDesignSystem.labelMedium.copyWith(
                    color: AppDesignSystem.warmBrown,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(width: AppDesignSystem.spaceXS),
            ],
            FilledButton(
              onPressed: () => context.push(
                isLoggedInPendingPayment ? '/registration-fee' : '/register',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppDesignSystem.warmBrown,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(
                  horizontal: AppDesignSystem.spaceMD,
                ),
              ),
              child: Text(
                isLoggedInPendingPayment ? 'Subscribe' : 'Join - \$10/Year',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// An inline subscription card for list views
class SubscriptionCard extends ConsumerWidget {
  final String? title;
  final String? subtitle;
  final IconData? icon;

  const SubscriptionCard({
    super.key,
    this.title,
    this.subtitle,
    this.icon,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authServiceProvider);
    final isLoggedInPendingPayment =
        authState.user != null && authState.pendingRegistrationFee;

    return Card(
      elevation: 2,
      margin: EdgeInsets.all(AppDesignSystem.spaceMD),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
      ),
      child: InkWell(
        onTap: () =>
            context.push(isLoggedInPendingPayment ? '/registration-fee' : '/register'),
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
        child: Padding(
          padding: EdgeInsets.all(AppDesignSystem.spaceMD),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(AppDesignSystem.spaceSM),
                decoration: BoxDecoration(
                  color: AppDesignSystem.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
                ),
                child: Icon(
                  icon ?? Icons.lock_outline,
                  color: AppDesignSystem.primary,
                  size: 32,
                ),
              ),
              SizedBox(width: AppDesignSystem.spaceMD),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title ?? 'Unlock More Content',
                      style: AppDesignSystem.titleMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: AppDesignSystem.spaceXS),
                    Text(
                      subtitle ?? 'Subscribe to see all available items',
                      style: AppDesignSystem.bodySmall.copyWith(
                        color: AppDesignSystem.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
