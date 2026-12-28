import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/core/design/muday_glass_surface.dart';
import 'package:zemen/features/auth/services/auth_service.dart';

/// Administrator-only operational overview. The RPC performs the authoritative
/// admin check and returns aggregates only, never query text or user content.
class AdminOperationalHealthScreen extends ConsumerStatefulWidget {
  const AdminOperationalHealthScreen({super.key});

  @override
  ConsumerState<AdminOperationalHealthScreen> createState() =>
      _AdminOperationalHealthScreenState();
}

class _AdminOperationalHealthScreenState
    extends ConsumerState<AdminOperationalHealthScreen> {
  Map<String, dynamic>? _data;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (_loading) return;
    final adminUserId = ref.read(authServiceProvider).user?.id;
    if (ref.read(authServiceProvider).user?.isAdmin != true || adminUserId == null) {
      setState(() => _error = 'Administrator access is required.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await Supabase.instance.client.rpc(
        'get_admin_operational_metrics',
      );
      if (!mounted || ref.read(authServiceProvider).user?.id != adminUserId ||
          ref.read(authServiceProvider).user?.isAdmin != true) return;
      setState(() {
        _data = Map<String, dynamic>.from(result as Map);
        _loading = false;
      });
    } catch (error) {
      if (!mounted || ref.read(authServiceProvider).user?.id != adminUserId) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = ref.watch(authServiceProvider).user?.isAdmin == true;
    final theme = Theme.of(context);
    if (!isAdmin) {
      return Scaffold(
        appBar: AppBar(
            flexibleSpace: MudayGlassSurface(
              borderRadius: 0,
              blur: 18,
              tintOpacity: 0.42,
              borderOpacity: 0.22,
              shadow: false,
              child: const SizedBox.expand(),
            ),title: const Text('Operational health')),
        body: const Center(child: Text('Administrator access is required.')),
      );
    }

    final platform = Map<String, dynamic>.from(_data?['platform'] ?? {});
    final database = Map<String, dynamic>.from(_data?['database'] ?? {});
    final queries = Map<String, dynamic>.from(_data?['query_performance'] ?? {});

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Operational health'),
        actions: [
          IconButton(
            tooltip: 'Refresh metrics',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(2, 8, 2, 20),
          children: [
            Text(
              'MARKETPLACE OPERATIONS',
              style: theme.textTheme.labelSmall?.copyWith(
                letterSpacing: 1.1,
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Live aggregate indicators from the production database.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            if (_loading && _data == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 42),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              _HealthMessage(message: _error!, onRetry: _load)
            else if (_data != null) ...[
              _HealthSection(
                title: 'Marketplace',
                icon: Icons.storefront_outlined,
                children: [
                  _HealthMetric(label: 'Registered users', value: _number(platform['total_users'])),
                  _HealthMetric(label: 'New users · 24h', value: _number(platform['new_users_24h'])),
                  _HealthMetric(label: 'Total sellers', value: _number(platform['total_sellers'])),
                  _HealthMetric(label: 'Pending sellers', value: _number(platform['pending_sellers'])),
                  _HealthMetric(label: 'Approved sellers', value: _number(platform['approved_sellers'])),
                  _HealthMetric(label: 'Total products', value: _number(platform['total_products'])),
                  _HealthMetric(label: 'Pending products', value: _number(platform['pending_products'])),
                  _HealthMetric(label: 'Approved products', value: _number(platform['approved_products'])),
                  _HealthMetric(label: 'Total orders', value: _number(platform['total_orders'])),
                  _HealthMetric(label: 'Orders · 24h', value: _number(platform['orders_24h'])),
                  _HealthMetric(label: 'Paid ETB orders', value: _number(platform['paid_etb_orders'])),
                  _HealthMetric(
                    label: 'Paid ETB revenue',
                    value: 'ETB ${_number(platform['paid_etb_revenue'])}',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _HealthSection(
                title: 'Trust and reliability',
                icon: Icons.shield_outlined,
                children: [
                  _HealthMetric(label: 'Open content reports', value: _number(platform['open_content_reports'])),
                  _HealthMetric(label: 'Crash reports · 24h', value: _number(platform['crash_reports_24h'])),
                  _HealthMetric(label: 'Fatal crashes · 24h', value: _number(platform['fatal_crash_reports_24h'])),
                  _HealthMetric(label: 'Audit events · 24h', value: _number(platform['audit_events_24h'])),
                ],
              ),
              const SizedBox(height: 12),
              _HealthSection(
                title: 'Database health',
                icon: Icons.storage_outlined,
                children: [
                  _HealthMetric(label: 'Database size', value: _bytes(database['database_size_bytes'])),
                  _HealthMetric(label: 'Public tables', value: _number(database['public_table_count'])),
                  _HealthMetric(label: 'Estimated live rows', value: _number(database['public_live_rows_estimate'])),
                  _HealthMetric(label: 'Estimated dead rows', value: _number(database['public_dead_rows_estimate'])),
                  _HealthMetric(label: 'Sequential scans', value: _number(database['public_seq_scans'])),
                  _HealthMetric(label: 'Index scans', value: _number(database['public_index_scans'])),
                ],
              ),
              const SizedBox(height: 12),
              _HealthSection(
                title: 'Query performance',
                icon: Icons.speed_rounded,
                children: [
                  _HealthMetric(label: 'Tracked statements', value: _number(queries['tracked_statements'])),
                  _HealthMetric(label: 'Recorded calls', value: _number(queries['total_calls'])),
                  _HealthMetric(label: 'Cumulative execution', value: '${_number(queries['total_execution_ms'])} ms'),
                  _HealthMetric(label: 'Mean latency ≥ 100 ms', value: _number(queries['statements_over_100ms_mean'])),
                  _HealthMetric(label: 'Maximum latency ≥ 1 s', value: _number(queries['statements_over_1s_max'])),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Database row counts are PostgreSQL estimates. Query statistics are cumulative since the statistics collector was last reset and include Supabase platform queries as well as application queries. Revenue includes only paid, non-cancelled ETB orders; direct seller settlements are excluded.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (_data?['generated_at'] != null) ...[
                const SizedBox(height: 6),
                Text(
                  'Updated ${_data!['generated_at']}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ] else
              const Center(child: Text('No operational metrics available.')),
            if (_loading && _data != null)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: LinearProgressIndicator(),
              ),
          ],
        ),
      ),
    );
  }

  String _number(dynamic value) {
    if (value == null) return '—';
    final number = num.tryParse(value.toString());
    if (number == null) return value.toString();
    return number.toStringAsFixed(number % 1 == 0 ? 0 : 2);
  }

  String _bytes(dynamic value) {
    final bytes = num.tryParse(value?.toString() ?? '');
    if (bytes == null) return '—';
    if (bytes >= 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
    }
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${bytes.toStringAsFixed(0)} bytes';
  }
}

class _HealthSection extends StatelessWidget {
  const _HealthSection({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MudayGlassSurface(
      margin: const EdgeInsets.only(bottom: 2),
      padding: const EdgeInsets.all(15),
      borderRadius: 18,
      blur: 10,
      tintOpacity: 0.92,
      borderOpacity: 0.48,
      shadow: false,
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary, size: 19),
                const SizedBox(width: 9),
                Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
    );
  }
}

class _HealthMetric extends StatelessWidget {
  const _HealthMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      container: true,
      label: '$label: $value',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HealthMessage extends StatelessWidget {
  const _HealthMessage({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 36),
        child: Column(
          children: [
            const Icon(Icons.error_outline_rounded, size: 38),
            const SizedBox(height: 10),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      );
}
