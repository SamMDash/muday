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
    final approvalStatus =
        (sellerProfile?['approvalStatus'] ?? sellerProfile?['approval_status'])
            ?.toString()
            .toLowerCase();
    final isVerified =
        sellerProfile?['isVerified'] == true ||
        sellerProfile?['isVerified'] == 'true' ||
        approvalStatus == 'approved';
    final verificationTitle = isVerified
        ? 'Verified Seller'
        : (approvalStatus == 'rejected'
              ? 'Verification Rejected'
              : 'Verification Pending');
    final verificationSubtitle = isVerified
        ? 'Your seller profile is approved. Keep your shop details and product information up to date.'
        : (approvalStatus == 'rejected'
              ? 'Your application was not approved. Contact support for guidance on the next steps.'
              : 'Your seller profile is awaiting review. You can prepare your shop profile; product submissions open after approval.');
    final verificationColor = isVerified
        ? AppDesignSystem.success
        : (approvalStatus == 'rejected'
              ? AppDesignSystem.error
              : AppDesignSystem.warning);

    final summaryAsync = ref.watch(sellerFulfillmentSummaryProvider);
    final summary = summaryAsync.asData?.value;
    final ordersCountStr = summaryAsync.isLoading || summary == null || summary['total_orders'] == null
        ? '—'
        : summary['total_orders'].toString();
    final rawRevenueByCurrency = summary?['revenue_by_currency'];
    final revenueEntries = rawRevenueByCurrency is Map
        ? rawRevenueByCurrency.entries
            .where((entry) => entry.value is num && (entry.value as num) > 0)
            .toList()
        : <MapEntry<dynamic, dynamic>>[];
    revenueEntries.sort((a, b) {
      final aCurrency = a.key.toString().toUpperCase();
      final bCurrency = b.key.toString().toUpperCase();
      if (aCurrency == 'ETB') return -1;
      if (bCurrency == 'ETB') return 1;
      return aCurrency.compareTo(bCurrency);
    });
    final salesStr = summaryAsync.isLoading || summary == null
        ? '—'
        : revenueEntries.isEmpty
            ? '—'
            : '${revenueEntries.first.key} ${(revenueEntries.first.value as num).toStringAsFixed(0)}'
                '${revenueEntries.length > 1 ? ' +${revenueEntries.length - 1} more' : ''}';
    final ratingVal = sellerProfile?['rating'];
    final ratingStr = ratingVal is num && ratingVal > 0 ? ratingVal.toStringAsFixed(1) : '—';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 20,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Seller workspace', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.35)),
            Text('Your store at a glance', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppDesignSystem.getResponsivePadding(context).left,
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
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(AppDesignSystem.space3),
                          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.7)),
                          boxShadow: [
                            BoxShadow(
                              color: Theme.of(context).colorScheme.shadow.withValues(alpha: 0.045),
                              blurRadius: 22,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Welcome, ${user?.name ?? 'Seller'}!',
                              style: AppDesignSystem.headlineSmall.copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            SizedBox(height: AppDesignSystem.spaceSM),
                            Text(
                              isVerified
                                  ? 'Your shop is approved. Keep your catalogue and business details current.'
                                  : (approvalStatus == 'rejected'
                                      ? 'Review your application status below and contact support if you need help.'
                                      : 'Your seller profile is awaiting review. You can prepare your shop while you wait.'),
                              style: AppDesignSystem.bodyMedium.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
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
                              label: 'Store status',
                              value: isVerified ? 'Live' : 'Setup',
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
                      if (isVerified) ...[
                        _buildQuickActionCard(
                          context,
                          icon: Icons.add_circle_outline,
                          title: 'Add Product',
                          subtitle: 'Submit a new listing for moderation',
                          onTap: () {
                            context.pushNamed('addProduct');
                          },
                        ),
                        SizedBox(height: AppDesignSystem.spaceSM),
                      ] else ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: verificationColor.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: verificationColor.withValues(alpha: 0.25)),
                          ),
                          child: Text(
                            'Product submissions unlock after your seller application is approved.',
                            style: AppDesignSystem.bodySmall.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        SizedBox(height: AppDesignSystem.spaceSM),
                      ],
                      _buildQuickActionCard(
                        context,
                        icon: Icons.inventory_outlined,
                        title: 'Manage Products',
                        subtitle: isVerified ? 'View and edit your product listings' : 'Review your existing listings and moderation status',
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
                        icon: Icons.query_stats_rounded,
                        title: 'Sales & Analytics',
                        subtitle: 'Review confirmed sales and fulfillment performance',
                        onTap: () {
                          context.pushNamed('sellerAnalytics');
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
    final theme = Theme.of(context);
    return Semantics(
      container: true,
      label: '$label: $value',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.11),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(icon, color: color, size: 19),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.trending_up_rounded,
                    size: 15,
                    color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.65),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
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
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: theme.colorScheme.primaryContainer, borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: theme.colorScheme.onPrimaryContainer, size: 21),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant), maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.arrow_forward_ios_rounded, size: 14, color: theme.colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
