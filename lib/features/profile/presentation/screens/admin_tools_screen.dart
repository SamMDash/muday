import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';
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
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Background Pattern Layer
          Positioned.fill(
            child: Image.asset(
              'assets/images/ethiopian_pattern_bg.jpg',
              fit: BoxFit.cover,
            ),
          ),

          // Gradient Veil for readability
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppDesignSystem.warmCream.withValues(alpha: 0.85),
                    AppDesignSystem.warmCream.withValues(alpha: 0.95),
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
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
                                    const SizedBox(height: 32),
                                  ],

                                  // Quick Stats Section
                                  _buildQuickStatsSection(context),
                                  const SizedBox(height: 32),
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
        ],
      ),
    );
  }

  Widget _buildAppBar(BuildContext context, bool isAdmin) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.4),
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
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppDesignSystem.heading, size: 20),
            ),
            title: Text(
              isAdmin ? 'Admin Tools' : 'Seller Tools',
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.heading,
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
            color: Colors.white.withValues(alpha: 0.4),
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
                        color: AppDesignSystem.heading.withValues(alpha: 0.6),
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
          color: AppDesignSystem.heading.withValues(alpha: 0.5),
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
                color: Colors.white.withValues(alpha: 0.4),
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
                            color: AppDesignSystem.heading.withValues(alpha: 0.6),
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
                    color: AppDesignSystem.heading.withValues(alpha: 0.3),
                  ),
                ],
              ),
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
                value: '4',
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
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: AppDesignSystem.warmGold, size: 24),
              const SizedBox(height: 12),
              Text(
                value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: AppDesignSystem.heading,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: AppDesignSystem.heading.withValues(alpha: 0.6),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
