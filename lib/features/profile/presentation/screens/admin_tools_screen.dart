import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';

class AdminToolsScreen extends ConsumerWidget {
  const AdminToolsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authServiceProvider);
    final isAdmin = authState.user?.isAdmin == true;
    final isSeller = authState.user?.isSeller == true;

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: AppBar(
        backgroundColor: AppDesignSystem.surface,
        elevation: 0,
        title: Text(
          isAdmin ? 'Admin Tools' : 'Seller Tools',
          style: const TextStyle(
            color: AppDesignSystem.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppDesignSystem.onSurface),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Card
              _buildHeaderCard(context, isAdmin, isSeller),
              const SizedBox(height: 32),

              // Common Tools (for both admin and seller)
              if (isSeller || isAdmin) ...[
                _buildSectionTitle(context, 'Product Management'),
                const SizedBox(height: 16),
                _buildToolCard(
                  context,
                  icon: Icons.add_circle_outline,
                  title: 'Add New Product',
                  description: 'Create and list a new product to your store',
                  gradient: [
                    Colors.green.shade400,
                    Colors.green.shade600,
                  ],
                  onTap: () => context.pushNamed('addProduct'),
                ),
                const SizedBox(height: 12),
                _buildToolCard(
                  context,
                  icon: Icons.inventory_2_outlined,
                  title: 'Manage Products',
                  description: 'Edit, update, or remove existing products',
                  gradient: [
                    Colors.blue.shade400,
                    Colors.blue.shade600,
                  ],
                  onTap: () {
                    if (isAdmin) {
                      context.pushNamed('adminProductManagement');
                    } else {
                      context.pushNamed('manageProducts');
                    }
                  },
                ),
                const SizedBox(height: 32),
              ],

              // Admin-Only Tools
              if (isAdmin) ...[
                _buildSectionTitle(context, 'Admin Controls'),
                const SizedBox(height: 16),
                _buildToolCard(
                  context,
                  icon: Icons.people_outline,
                  title: 'User Management',
                  description: 'Manage user accounts, roles, and permissions',
                  gradient: [
                    Colors.purple.shade400,
                    Colors.purple.shade600,
                  ],
                  onTap: () => context.pushNamed('adminUserManagement'),
                ),
                const SizedBox(height: 12),
                _buildToolCard(
                  context,
                  icon: Icons.store_outlined,
                  title: 'Seller Registration',
                  description: 'Approve and manage seller accounts',
                  gradient: [
                    Colors.teal.shade400,
                    Colors.teal.shade600,
                  ],
                  onTap: () => context.pushNamed('sellerRegistration'),
                ),
                const SizedBox(height: 12),
                _buildToolCard(
                  context,
                  icon: Icons.analytics_outlined,
                  title: 'Analytics & Reports',
                  description: 'View platform statistics and detailed reports',
                  gradient: [
                    Colors.orange.shade400,
                    Colors.orange.shade600,
                  ],
                  onTap: () => context.pushNamed('adminReports'),
                ),
                const SizedBox(height: 12),
                _buildToolCard(
                  context,
                  icon: Icons.shield_outlined,
                  title: 'System Settings',
                  description: 'Configure platform-wide settings and policies',
                  gradient: [
                    Colors.red.shade400,
                    Colors.red.shade600,
                  ],
                  onTap: () => context.pushNamed('adminSettings'),
                ),
                const SizedBox(height: 32),
              ],

              // Quick Stats Section
              _buildQuickStatsSection(context),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard(BuildContext context, bool isAdmin, bool isSeller) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppDesignSystem.primary.withValues(alpha: 0.1),
            AppDesignSystem.primary.withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppDesignSystem.primary.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  AppDesignSystem.primary,
                  AppDesignSystem.primary.withValues(alpha: 0.7),
                ],
              ),
            ),
            child: Icon(
              isAdmin ? Icons.admin_panel_settings : Icons.store,
              color: AppDesignSystem.onPrimary,
              size: 28,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAdmin ? 'Admin Dashboard' : 'Seller Dashboard',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppDesignSystem.primary,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  isAdmin
                      ? 'Full platform management access'
                      : 'Manage your store and inventory',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppDesignSystem.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 24,
          decoration: BoxDecoration(
            color: AppDesignSystem.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppDesignSystem.onSurface,
              ),
        ),
      ],
    );
  }

  Widget _buildToolCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String description,
    required List<Color> gradient,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppDesignSystem.outline,
              width: 1,
            ),
            color: AppDesignSystem.surface,
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Icon Container with Gradient
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: gradient,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    icon,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 16),

                // Text Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppDesignSystem.onSurface,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppDesignSystem.onSurfaceVariant,
                              height: 1.4,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),

                // Arrow Icon
                Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: AppDesignSystem.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickStatsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(context, 'Quick Stats'),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                context,
                label: 'Active Tools',
                value: '5+',
                icon: Icons.build_circle_outlined,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                context,
                label: 'Last Updated',
                value: 'Today',
                icon: Icons.schedule_outlined,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppDesignSystem.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppDesignSystem.outline,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: AppDesignSystem.primary,
            size: 20,
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppDesignSystem.primary,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppDesignSystem.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}
