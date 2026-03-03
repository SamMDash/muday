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
        actionText ?? (isLoggedInPendingPayment ? 'Subscribe' : 'Register');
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
        color: backgroundColor ?? AppDesignSystem.surface,
        border: Border.all(color: AppDesignSystem.outline),
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Icon
          Container(
            padding: EdgeInsets.all(AppDesignSystem.spaceMD),
            decoration: BoxDecoration(
              color: AppDesignSystem.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.workspace_premium,
              size: 48,
              color: AppDesignSystem.primary,
            ),
          ),
          
          SizedBox(height: AppDesignSystem.spaceMD),

          // Title
          Text(
            title ?? 'Unlock Full Experience',
            style: AppDesignSystem.headlineSmall.copyWith(
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),

          SizedBox(height: AppDesignSystem.spaceSM),

          // Message
          Text(
            message ?? 
                'Subscribe now to get unlimited access to all products, features, and exclusive deals.',
            style: AppDesignSystem.bodyMedium.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),

          SizedBox(height: AppDesignSystem.spaceLG),

          // Actions
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (shouldShowLoginOption) ...[
                OutlinedButton(
                  onPressed: () => context.push('/login'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppDesignSystem.primary,
                    side: BorderSide(color: AppDesignSystem.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: AppDesignSystem.spaceLG,
                      vertical: AppDesignSystem.spaceMD,
                    ),
                  ),
                  child: const Text('Login'),
                ),
                SizedBox(width: AppDesignSystem.spaceMD),
              ],
              
              FilledButton(
                onPressed: resolvedAction,
                style: FilledButton.styleFrom(
                  backgroundColor: AppDesignSystem.primary,
                  foregroundColor: AppDesignSystem.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: AppDesignSystem.spaceLG,
                    vertical: AppDesignSystem.spaceMD,
                  ),
                ),
                child: Text(resolvedActionText),
              ),
            ],
          ),
        ],
      ),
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
        color: AppDesignSystem.surface,
        border: Border(
          top: BorderSide(color: AppDesignSystem.outline),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline,
            size: 20,
            color: AppDesignSystem.onSurfaceVariant,
          ),
          SizedBox(width: AppDesignSystem.spaceSM),
          Expanded(
            child: Text(
              message ?? 'Preview mode • Subscribe to unlock full access',
              style: AppDesignSystem.bodyMedium.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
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
                child: const Text('Login'),
              ),
              SizedBox(width: AppDesignSystem.spaceXS),
            ],
            FilledButton(
              onPressed: () => context.push(
                isLoggedInPendingPayment ? '/registration-fee' : '/register',
              ),
              style: FilledButton.styleFrom(
                padding: EdgeInsets.symmetric(
                  horizontal: AppDesignSystem.spaceMD,
                ),
              ),
              child: Text(isLoggedInPendingPayment ? 'Subscribe' : 'Register'),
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
