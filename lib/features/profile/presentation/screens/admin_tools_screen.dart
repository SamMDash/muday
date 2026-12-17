import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/services/security/screenshot_protection_service.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/admin/presentation/screens/professional_analytics_dashboard.dart';
import 'package:zemen/features/admin/presentation/screens/admin_crash_reports_screen.dart';
import 'package:zemen/features/admin/presentation/screens/admin_audit_trail_screen.dart';
import 'package:zemen/features/admin/presentation/screens/admin_operational_health_screen.dart';
import 'package:zemen/features/admin/presentation/screens/admin_content_reports_screen.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

class AdminToolsScreen extends ConsumerWidget {
  const AdminToolsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authServiceProvider);
    final isAdmin = authState.user?.isAdmin == true;
    final isSeller = authState.user?.isSeller == true;
    final theme = Theme.of(context);
    final isDesktop = WebLayout.isDesktopWeb(context);

    final sellerTools = <_AdminTool>[
      _AdminTool(
        icon: Icons.add_box_outlined,
        title: 'Add a product',
        description: 'Create a new listing for your approved seller account.',
        accent: AppDesignSystem.success,
        onTap: () => context.pushNamed('addProduct'),
      ),
      _AdminTool(
        icon: Icons.inventory_2_outlined,
        title: 'Manage products',
        description: 'Review, edit, and maintain your product listings.',
        accent: AppDesignSystem.info,
        onTap: () => context.pushNamed('manageProducts'),
      ),
      _AdminTool(
        icon: Icons.local_shipping_outlined,
        title: 'Orders & fulfillment',
        description: 'Track incoming orders and fulfillment progress.',
        accent: const Color(0xFFB7791F),
        onTap: () => context.pushNamed('sellerOrders'),
      ),
      _AdminTool(
        icon: Icons.storefront_outlined,
        title: 'Seller dashboard',
        description: 'Monitor your store, sales, and activity.',
        accent: const Color(0xFF7662A8),
        onTap: () => context.pushNamed('sellerDashboard'),
      ),
    ];

    final adminCatalogueTools = <_AdminTool>[
      _AdminTool(
        icon: Icons.fact_check_outlined,
        title: 'Product moderation',
        description: 'Review product submissions and manage marketplace visibility.',
        accent: AppDesignSystem.info,
        onTap: () => context.pushNamed('adminProductManagement'),
      ),
    ];

    final adminTools = <_AdminTool>[
      _AdminTool(
        icon: Icons.people_alt_outlined,
        title: 'User management',
        description: 'Manage accounts, roles, and access permissions.',
        accent: const Color(0xFF7662A8),
        onTap: () => context.pushNamed('adminUserManagement'),
      ),
      _AdminTool(
        icon: Icons.fact_check_outlined,
        title: 'Seller approvals',
        description: 'Review applications and manage seller approval status.',
        accent: AppDesignSystem.success,
        onTap: () => context.pushNamed('adminSellerApprovals'),
      ),
      _AdminTool(
        icon: Icons.person_add_alt_1_outlined,
        title: 'Seller registration',
        description: 'Create an approved seller profile and send a secure account invitation.',
        accent: AppDesignSystem.primary,
        onTap: () => context.pushNamed(
          'sellerRegistration',
          queryParameters: const {'adminCreated': 'true'},
        ),
      ),
      _AdminTool(
        icon: Icons.flag_outlined,
        title: 'Content moderation',
        description: 'Review user reports and record moderation outcomes.',
        accent: const Color(0xFF9B6A43),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AdminContentReportsScreen()),
        ),
      ),
      _AdminTool(
        icon: Icons.speed_rounded,
        title: 'Operational health',
        description: 'Monitor marketplace activity, crash rates and database performance.',
        accent: const Color(0xFF477C9B),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AdminOperationalHealthScreen()),
        ),
      ),
      _AdminTool(
        icon: Icons.monitor_heart_outlined,
        title: 'Crash reports',
        description: 'Review fatal and non-fatal app errors across platforms.',
        accent: const Color(0xFFB45353),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AdminCrashReportsScreen()),
        ),
      ),
      _AdminTool(
        icon: Icons.history_rounded,
        title: 'Audit trail',
        description: 'Inspect administrator and platform changes over time.',
        accent: const Color(0xFF347B72),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AdminAuditTrailScreen()),
        ),
      ),
      _AdminTool(
        icon: Icons.query_stats_rounded,
        title: 'Analytics & reports',
        description: 'Explore platform performance and reports.',
        accent: const Color(0xFFB7791F),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const ProfessionalAnalyticsDashboard(),
          ),
        ),
      ),
    ];

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context, isAdmin),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1040),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            isDesktop ? 32 : 18,
                            22,
                            isDesktop ? 32 : 18,
                            30,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildHero(context, isAdmin),
                              const SizedBox(height: 28),
                              if (isSeller) ...[
                                _buildSectionHeading(
                                  context,
                                  title: 'STORE OPERATIONS',
                                  subtitle: 'Products, orders, and storefront activity',
                                  count: sellerTools.length,
                                ),
                                const SizedBox(height: 13),
                                _buildToolGrid(context, sellerTools),
                                const SizedBox(height: 30),
                              ],
                              if (isAdmin) ...[
                                _buildSectionHeading(
                                  context,
                                  title: 'CATALOGUE MODERATION',
                                  subtitle: 'Review product submissions and marketplace visibility',
                                  count: adminCatalogueTools.length,
                                ),
                                const SizedBox(height: 13),
                                _buildToolGrid(context, adminCatalogueTools),
                                const SizedBox(height: 28),
                                _buildSectionHeading(
                                  context,
                                  title: 'PLATFORM ADMINISTRATION',
                                  subtitle: 'Manage marketplace users and platform health',
                                  count: adminTools.length + 1,
                                ),
                                const SizedBox(height: 13),
                                _buildToolGrid(context, adminTools),
                                const SizedBox(height: 12),
                                _buildScreenshotProtectionCard(context, ref),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (isDesktop) ...[
                      const SizedBox(height: 24),
                      const WebFooter(),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context, bool isAdmin) {
    final theme = Theme.of(context);
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface.withValues(alpha: 0.94),
            border: Border(
              bottom: BorderSide(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.18),
              ),
            ),
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              tooltip: 'Back',
              onPressed: () => context.pop(),
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: theme.colorScheme.onSurface,
                size: 19,
              ),
            ),
            titleSpacing: 4,
            title: Text(
              isAdmin ? 'Admin management' : 'MUDAY Studio',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.25,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHero(BuildContext context, bool isAdmin) {
    final theme = Theme.of(context);
    final foreground = theme.colorScheme.onSurface;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppDesignSystem.warmGold.withValues(alpha: 0.26),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: AppDesignSystem.warmGold.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(17),
            ),
            child: Icon(
              isAdmin
                  ? Icons.admin_panel_settings_rounded
                  : Icons.storefront_rounded,
              color: AppDesignSystem.warmGold,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAdmin ? 'Your control centre' : 'Your seller workspace',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.55,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  isAdmin
                      ? 'Manage the marketplace and oversee day-to-day operations.'
                      : 'Everything you need to run your MUDAY store.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeading(
    BuildContext context, {
    required String title,
    required String subtitle,
    required int count,
  }) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.75,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '$count tools',
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildToolGrid(BuildContext context, List<_AdminTool> tools) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 760
            ? 3
            : constraints.maxWidth >= 500
                ? 2
                : 1;
        const spacing = 11.0;
        final width =
            (constraints.maxWidth - (spacing * (columns - 1))) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: tools
              .map(
                (tool) => SizedBox(
                  width: width,
                  child: _buildToolCard(context, tool),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _buildToolCard(BuildContext context, _AdminTool tool) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: tool.onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          constraints: const BoxConstraints(minHeight: 126),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.75),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 39,
                    height: 39,
                    decoration: BoxDecoration(
                      color: tool.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(tool.icon, color: tool.accent, size: 21),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.arrow_outward_rounded,
                    size: 17,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 13),
              Text(
                tool.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                tool.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScreenshotProtectionCard(BuildContext context, WidgetRef ref) {
    final policy = ref.watch(screenshotProtectionProvider);
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          SwitchListTile.adaptive(
            value: policy.enabled,
            onChanged: policy.isLoading || policy.isSaving
                ? null
                : (enabled) => ref
                    .read(screenshotProtectionProvider.notifier)
                    .setEnabled(enabled),
            secondary: Container(
              width: 39,
              height: 39,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                policy.enabled
                    ? Icons.screen_lock_portrait_rounded
                    : Icons.screenshot_monitor_rounded,
                color: theme.colorScheme.primary,
                size: 21,
              ),
            ),
            title: Text(
              'Screenshot protection',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            subtitle: Text(
              policy.isLoading
                  ? 'Loading the platform-wide policy…'
                  : policy.enabled
                      ? 'Enabled on Android devices.'
                      : 'Disabled on Android devices.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          if (policy.isSaving || policy.isLoading)
            const LinearProgressIndicator(minHeight: 2),
          if (policy.error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 7, 16, 12),
              child: Text(
                'Could not update the policy: ${policy.error}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'This is a global app policy. Android clients apply the change when they open or return to the app. iOS and web do not expose an equivalent API to block screenshots.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminTool {
  const _AdminTool({
    required this.icon,
    required this.title,
    required this.description,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color accent;
  final VoidCallback onTap;
}
