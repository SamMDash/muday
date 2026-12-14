import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/services/security/screenshot_protection_service.dart';
import 'package:zemen/features/admin/presentation/screens/professional_analytics_dashboard.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

class AdminToolsScreen extends ConsumerWidget {
  const AdminToolsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authServiceProvider);
    final isAdmin = authState.user?.isAdmin == true;
    final isSeller = authState.user?.isSeller == true;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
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
                            constraints: const BoxConstraints(maxWidth: 960),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: WebLayout.isDesktopWeb(context) ? 32 : 16,
                                vertical: 20,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Header Card
                                  _buildHeaderCard(context, isAdmin, isSeller),
                                  const SizedBox(height: 32),

                                  // Common Tools (for both admin and seller)
                                  if (isSeller || isAdmin) ...[
                                    _buildSectionTitle(context, 'PRODUCT MANAGEMENT'),
                                    const SizedBox(height: 16),
                                    _buildToolCard(
                                      context,
                                      icon: Icons.add_circle_outline,
                                      title: 'Add New Product',
                                      description: 'Create and list a new product to your store',
                                      color: AppDesignSystem.success,
                                      onTap: () => context.pushNamed('addProduct'),
                                    ),
                                    const SizedBox(height: 12),
                                    _buildToolCard(
                                      context,
                                      icon: Icons.inventory_2_outlined,
                                      title: 'Manage Products',
                                      description: 'Edit, update, or remove existing products',
                                      color: AppDesignSystem.info,
                                      onTap: () {
                                        if (isAdmin) {
                                          context.pushNamed('adminProductManagement');
                                        } else {
                                          context.pushNamed('manageProducts');
                                        }
                                      },
                                    ),
                                    const SizedBox(height: 12),
                                    _buildToolCard(
                                      context,
                                      icon: Icons.local_shipping_outlined,
                                      title: 'Orders & Fulfillment',
                                      description: 'Manage incoming orders and update fulfillment tracking',
                                      color: Colors.amber.shade800,
                                      onTap: () => context.pushNamed('sellerOrders'),
                                    ),
                                    const SizedBox(height: 12),
                                    _buildToolCard(
                                      context,
                                      icon: Icons.dashboard_outlined,
                                      title: 'Seller Dashboard',
                                      description: 'View store statistics, revenue, and fulfillment summary',
                                      color: Colors.deepPurple,
                                      onTap: () => context.pushNamed('sellerDashboard'),
                                    ),
                                    const SizedBox(height: 32),
                                  ],

                                  // Admin-Only Tools
                                  if (isAdmin) ...[
                                    _buildSectionTitle(context, 'ADMIN CONTROLS'),
                                    const SizedBox(height: 16),
                                    _buildToolCard(
                                      context,
                                      icon: Icons.people_outline,
                                      title: 'User Management',
                                      description: 'Manage user accounts, roles, and permissions',
                                      color: Colors.purple,
                                      onTap: () => context.pushNamed('adminUserManagement'),
                                    ),
                                    const SizedBox(height: 12),
                                    _buildToolCard(
                                      context,
                                      icon: Icons.store_outlined,
                                      title: 'Seller Registration',
                                      description: 'Approve and manage seller accounts',
                                      color: AppDesignSystem.primaryVariant,
                                      onTap: () => context.pushNamed(
                                        'sellerRegistration',
                                        queryParameters: const {'adminCreated': 'true'},
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    _buildToolCard(
                                      context,
                                      icon: Icons.analytics_outlined,
                                      title: 'Analytics & Reports',
                                      description: 'View platform statistics and detailed reports',
                                      color: AppDesignSystem.warning,
                                      onTap: () => Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (context) => const ProfessionalAnalyticsDashboard(),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    _buildScreenshotProtectionCard(context, ref),
                                    const SizedBox(height: 32),
                                  ],

                                  // Quick Stats Section
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (WebLayout.isDesktopWeb(context)) ...[
                          const SizedBox(height: 40),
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
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.94),
            border: Border(
              bottom: BorderSide(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              onPressed: () => context.pop(),
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: Theme.of(context).colorScheme.onSurface, size: 20),
            ),
            title: Text(
              isAdmin ? 'Admin Tools' : 'Seller Tools',
              style: AppDesignSystem.titleMedium.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard(BuildContext context, bool isAdmin, bool isSeller) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
                  border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
                ),
                child: Icon(
                  isAdmin ? Icons.admin_panel_settings_rounded : Icons.storefront_rounded,
                  color: AppDesignSystem.warmGold,
                  size: 32,
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAdmin ? 'Admin Dashboard' : 'Seller Dashboard',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: AppDesignSystem.heading,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isAdmin
                          ? 'Full platform management access'
                          : 'Manage your store and inventory',
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w900,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildToolCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String description,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.96),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: color, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppDesignSystem.heading,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          description,
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                            height: 1.3,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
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
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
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
            secondary: Icon(
              policy.enabled
                  ? Icons.screen_lock_portrait_rounded
                  : Icons.screenshot_monitor_rounded,
              color: theme.colorScheme.primary,
            ),
            title: Text(
              'Screenshot protection',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              policy.isLoading
                  ? 'Loading the platform-wide policy…'
                  : policy.enabled
                      ? 'Blocked on Android devices, including screen recording.'
                      : 'Allowed on Android devices.',
            ),
          ),
          if (policy.isSaving || policy.isLoading)
            const LinearProgressIndicator(minHeight: 2),
          if (policy.error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Text(
                'Could not update the policy: ${policy.error}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Text(
              'This is a global app policy. Android clients apply the change when they open or return to the app. iOS and web do not expose an equivalent API to block screenshots.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }


}
