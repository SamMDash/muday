import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/sellers/presentation/providers/seller_fulfillment_provider.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

class SellerAnalyticsScreen extends ConsumerWidget {
  const SellerAnalyticsScreen({super.key});

  int _count(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  double _amount(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authServiceProvider);
    if (authState.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (authState.user?.isSeller != true) {
      return Scaffold(
        appBar: AppBar(title: const Text('Sales & analytics')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('Seller access is required to view sales analytics.'),
          ),
        ),
      );
    }

    final summaryAsync = ref.watch(sellerFulfillmentSummaryProvider);
    final theme = Theme.of(context);
    final isDesktop = WebLayout.isDesktopWeb(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
        ),
        title: Text(
          'Sales & analytics',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.35,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh analytics',
            onPressed: () => ref.invalidate(sellerFulfillmentSummaryProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(sellerFulfillmentSummaryProvider),
        child: summaryAsync.when(
          loading: () => ListView(
            physics: AlwaysScrollableScrollPhysics(),
            children: [
              SizedBox(height: 220),
              Center(child: CircularProgressIndicator()),
            ],
          ),
          error: (_, __) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 100),
              Icon(Icons.analytics_outlined, size: 42, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(height: 14),
              Text(
                'Analytics could not be loaded',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Check your connection and try again.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              Center(
                child: FilledButton.tonal(
                  onPressed: () => ref.invalidate(sellerFulfillmentSummaryProvider),
                  child: const Text('Try again'),
                ),
              ),
            ],
          ),
          data: (summary) {
            final totalOrders = _count(summary, 'total_orders');
            final activeOrders = _count(summary, 'active_orders');
            final packages = _count(summary, 'total_packages');
            final pendingSettlement = _count(summary, 'pending_settlement_count');
            final statuses = <(String, int)>[
              ('Processing', _count(summary, 'processing')),
              ('Shipped', _count(summary, 'shipped')),
              ('Delivered', _count(summary, 'delivered')),
              ('Cancelled', _count(summary, 'cancelled')),
            ];
            final rawRevenue = summary['revenue_by_currency'];
            final revenue = rawRevenue is Map
                ? rawRevenue.entries
                    .map((entry) => MapEntry(
                          entry.key.toString().toUpperCase(),
                          _amount(entry.value),
                        ))
                    .where((entry) => entry.value > 0)
                    .toList()
                : <MapEntry<String, double>>[];
            revenue.sort((a, b) {
              if (a.key == 'ETB') return -1;
              if (b.key == 'ETB') return 1;
              return a.key.compareTo(b.key);
            });

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1000),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.getResponsivePadding(context).left, vertical: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: theme.colorScheme.outlineVariant,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Your store, in numbers',
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Confirmed sales and fulfillment activity across your shop.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final columns = constraints.maxWidth >= 680 ? 4 : 2;
                              final width = (constraints.maxWidth - (columns - 1) * 10) / columns;
                              final metrics = <(String, String, IconData)>[
                                ('Orders', totalOrders.toString(), Icons.shopping_bag_outlined),
                                ('Active orders', activeOrders.toString(), Icons.local_shipping_outlined),
                                ('Fulfillment packages', packages.toString(), Icons.inventory_2_outlined),
                                ('Pending settlement', pendingSettlement.toString(), Icons.pending_actions_outlined),
                              ];
                              return Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: metrics.map((metric) => SizedBox(
                                  width: width,
                                  child: _MetricCard(
                                    title: metric.$1,
                                    value: metric.$2,
                                    icon: metric.$3,
                                  ),
                                )).toList(),
                              );
                            },
                          ),
                          const SizedBox(height: 22),
                          _SectionCard(
                            title: 'Confirmed sales',
                            subtitle: 'Platform-paid orders and direct payments you have explicitly confirmed.',
                            child: revenue.isEmpty
                                ? Text(
                                    'No confirmed sales have been recorded yet.',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  )
                                : Column(
                                    children: revenue.map((entry) => Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              entry.key,
                                              style: theme.textTheme.titleSmall?.copyWith(
                                                color: theme.colorScheme.onSurfaceVariant,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            '\${entry.key} \${entry.value.toStringAsFixed(2)}',
                                            style: theme.textTheme.titleMedium?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              fontFeatures: const [FontFeature.tabularFigures()],
                                            ),
                                          ),
                                        ],
                                      ),
                                    )).toList(),
                                  ),
                          ),
                          const SizedBox(height: 16),
                          _SectionCard(
                            title: 'Fulfillment status',
                            subtitle: 'Current seller packages grouped by their latest status.',
                            child: Column(
                              children: statuses.map((entry) {
                                final value = entry.$2;
                                final fraction = packages > 0
                                    ? (value / packages).clamp(0.0, 1.0).toDouble()
                                    : 0.0;
                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 9),
                                  child: Column(
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(child: Text(entry.$1, style: theme.textTheme.bodyMedium)),
                                          Text(
                                            value.toString(),
                                            style: theme.textTheme.labelLarge?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              fontFeatures: const [FontFeature.tabularFigures()],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 7),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: LinearProgressIndicator(
                                          value: fraction,
                                          minHeight: 7,
                                          backgroundColor: theme.colorScheme.surfaceContainerHighest,
                                          color: theme.colorScheme.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Direct settlement is tracked separately from platform payment status. Only confirmed receipts are included in seller sales totals.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (isDesktop) ...[
                  const SizedBox(height: 28),
                  const WebFooter(),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  final String title;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 116),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const Spacer(),
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 3),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}
