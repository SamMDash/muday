import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/design/app_design_system.dart';
import '../../../auth/services/auth_service.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';
import 'package:zemen/features/sellers/presentation/providers/seller_fulfillment_provider.dart';

/// Seller Dashboard Screen
/// Main dashboard for sellers to manage their business
class SellerDashboardScreen extends ConsumerWidget {
  const SellerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authServiceProvider);
    final user = authState.user;
    final sellerProfile = user?.sellerProfile;
    final isVerified =
        sellerProfile?['isVerified'] == true ||
        sellerProfile?['isVerified'] == 'true';
    final approvalStatus =
        (sellerProfile?['approvalStatus'] ?? sellerProfile?['approval_status'])
            ?.toString()
            .toLowerCase();
    final verificationTitle = isVerified
        ? 'Verified Seller'
        : (approvalStatus == 'rejected'
              ? 'Verification Rejected'
              : 'Verification Pending');
    final verificationSubtitle = isVerified
        ? 'Your account is verified and customers will see the verification badge.'
        : (approvalStatus == 'rejected'
              ? 'Please contact support to update your documents and try again.'
              : 'Your seller account is under review. This usually takes 1-2 business days.');
    final verificationColor = isVerified
        ? AppDesignSystem.success
        : (approvalStatus == 'rejected'
              ? AppDesignSystem.error
              : AppDesignSystem.warning);

    final summaryAsync = ref.watch(sellerFulfillmentSummaryProvider);
    final summary = summaryAsync.asData?.value;
    final ordersCountStr = summaryAsync.isLoading
        ? '—'
        : (summary?['total_orders']?.toString() ?? '0');
    final salesStr = summaryAsync.isLoading
        ? '—'
        : (summary?['total_revenue'] != null
            ? 'ETB ${(summary!['total_revenue'] as num).toStringAsFixed(0)}'
            : 'ETB 0');
    final ratingVal = sellerProfile?['rating'];
    final ratingStr = ratingVal != null ? ratingVal.toString() : '—';

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: AppBar(
        backgroundColor: AppDesignSystem.background,
        elevation: 0,
        title: Text('Seller Dashboard', style: AppDesignSystem.headlineSmall),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: WebLayout.isDesktopWeb(context) ? 32 : AppDesignSystem.spaceLG,
                    vertical: AppDesignSystem.spaceLG,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Welcome Card
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(AppDesignSystem.spaceLG),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppDesignSystem.primary,
                              AppDesignSystem.primary.withValues(alpha: 0.8),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(AppDesignSystem.space3),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Welcome, ${user?.name ?? 'Seller'}!',
                              style: AppDesignSystem.headlineSmall.copyWith(
                                color: AppDesignSystem.onPrimary,
                              ),
                            ),
                            SizedBox(height: AppDesignSystem.spaceSM),
                            Text(
                              'Your seller profile is under review. You can start adding products now.',
                              style: AppDesignSystem.bodyMedium.copyWith(
                                color: AppDesignSystem.onPrimary.withValues(alpha: 0.9),
                              ),
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: AppDesignSystem.spaceLG),

                      // Quick Stats
                      Text('Quick Stats', style: AppDesignSystem.titleLarge),
                      SizedBox(height: AppDesignSystem.spaceMD),
                      Row(
                        children: [
                          Expanded(
                            child: _buildStatCard(
                              context,
                              icon: Icons.shopping_bag_outlined,
                              label: 'Products',
                              value: '—',
                              color: AppDesignSystem.primary,
                            ),
                          ),
                          SizedBox(width: AppDesignSystem.spaceMD),
                          Expanded(
                            child: _buildStatCard(
                              context,
                              icon: Icons.shopping_cart_outlined,
                              label: 'Orders',
                              value: ordersCountStr,
                              color: AppDesignSystem.success,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: AppDesignSystem.spaceMD),
                      Row(
                        children: [
                          Expanded(
                            child: _buildStatCard(
                              context,
                              icon: Icons.star_outline,
                              label: 'Rating',
                              value: ratingStr,
                              color: AppDesignSystem.warning,
                            ),
                          ),
                          SizedBox(width: AppDesignSystem.spaceMD),
                          Expanded(
                            child: _buildStatCard(
                              context,
                              icon: Icons.monetization_on_outlined,
                              label: 'Sales',
                              value: salesStr,
                              color: AppDesignSystem.info,
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: AppDesignSystem.spaceLG),

                      // Quick Actions
                      Text('Quick Actions', style: AppDesignSystem.titleLarge),
                      SizedBox(height: AppDesignSystem.spaceMD),
                      _buildQuickActionCard(
                        context,
                        icon: Icons.add_circle_outline,
                        title: 'Add Product',
                        subtitle: 'List a new product in your store',
                        onTap: () {
                          context.pushNamed('addProduct');
                        },
                      ),
                      SizedBox(height: AppDesignSystem.spaceSM),
                      _buildQuickActionCard(
                        context,
                        icon: Icons.inventory_outlined,
                        title: 'Manage Products',
                        subtitle: 'View and edit your product listings',
                        onTap: () {
                          context.pushNamed('manageProducts');
                        },
                      ),
                      SizedBox(height: AppDesignSystem.spaceSM),
                      _buildQuickActionCard(
                        context,
                        icon: Icons.receipt_long_outlined,
                        title: 'View Orders',
                        subtitle: 'Check and process customer orders',
                        onTap: () {
                          context.pushNamed('sellerOrders');
                        },
                      ),
                      SizedBox(height: AppDesignSystem.spaceSM),
                      _buildQuickActionCard(
                        context,
                        icon: Icons.person_outline,
                        title: 'Edit Profile',
                        subtitle: 'Update your seller profile information',
                        onTap: () {
                          context.pushNamed('myInfo');
                        },
                      ),

                      SizedBox(height: AppDesignSystem.spaceLG),

                      // Verification Status
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(AppDesignSystem.spaceMD),
                        decoration: BoxDecoration(
                          color: verificationColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(AppDesignSystem.space2),
                          border: Border.all(
                            color: verificationColor.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isVerified
                                  ? Icons.verified_outlined
                                  : (approvalStatus == 'rejected'
                                        ? Icons.block_outlined
                                        : Icons.pending_outlined),
                              color: verificationColor,
                            ),
                            SizedBox(width: AppDesignSystem.spaceSM),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    verificationTitle,
                                    style: AppDesignSystem.titleSmall.copyWith(
                                      color: verificationColor,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    verificationSubtitle,
                                    style: AppDesignSystem.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (WebLayout.isDesktopWeb(context)) ...[
              const SizedBox(height: 60),
              const WebFooter(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppDesignSystem.space2),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 32),
          SizedBox(height: AppDesignSystem.spaceSM),
          Text(
            value,
            style: AppDesignSystem.headlineSmall.copyWith(color: color),
          ),
          SizedBox(height: 4),
          Text(
            label,
            style: AppDesignSystem.bodySmall.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: AppDesignSystem.cardElevation,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDesignSystem.space2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDesignSystem.space2),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(AppDesignSystem.spaceMD),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(AppDesignSystem.spaceSM),
                decoration: BoxDecoration(
                  color: AppDesignSystem.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppDesignSystem.space2),
                ),
                child: Icon(icon, color: AppDesignSystem.primary, size: 32),
              ),
              SizedBox(width: AppDesignSystem.spaceMD),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppDesignSystem.titleMedium),
                    SizedBox(height: 4),
                    Text(
                      subtitle,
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
