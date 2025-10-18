import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/auth/services/auth_service.dart';

/// PersonalizedHeader displays a welcome message and quick actions for the user
class PersonalizedHeader extends ConsumerWidget {
  const PersonalizedHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authServiceProvider);
    final user = authState.user;
    final isMobile = AppDesignSystem.isMobile(context);

    return Container(
      padding: EdgeInsets.only(
        left: AppDesignSystem.getResponsiveValue(
          context,
          mobile: AppDesignSystem.spaceLG,
          tablet: AppDesignSystem.spaceXL,
          desktop: AppDesignSystem.space2XL,
        ),
        right: AppDesignSystem.getResponsiveValue(
          context,
          mobile: AppDesignSystem.spaceLG,
          tablet: AppDesignSystem.spaceXL,
          desktop: AppDesignSystem.space2XL,
        ),
        top: 0, // Remove top padding to eliminate space above
        bottom: 0, // Remove bottom padding to eliminate space below
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppDesignSystem.primary.withValues(alpha: 0.05),
            AppDesignSystem.surfaceContainer.withValues(alpha: 0.03),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome Message
          _buildWelcomeMessage(context, user, isMobile),
        ],
      ),
    );
  }

  Widget _buildWelcomeMessage(
    BuildContext context,
    dynamic user,
    bool isMobile,
  ) {
    final hour = DateTime.now().hour;
    final timeOfDay =
        hour < 12
            ? 'morning'
            : hour < 17
            ? 'afternoon'
            : 'evening';
    final userName = user?.name?.split(' ').first ?? 'there';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Good $timeOfDay, $userName! 👋',
          style:
              isMobile
                  ? AppDesignSystem.headlineSmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppDesignSystem.onSurface,
                  )
                  : AppDesignSystem.headlineMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppDesignSystem.onSurface,
                  ),
        ),
        SizedBox(height: AppDesignSystem.spaceXS),
        Text(
          'Discover amazing products curated just for you',
          style: AppDesignSystem.bodyMedium.copyWith(
            color: AppDesignSystem.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
