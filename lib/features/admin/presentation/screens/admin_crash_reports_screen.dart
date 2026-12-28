import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/core/design/muday_glass_surface.dart';
import 'package:zemen/features/auth/services/auth_service.dart';

/// Administrator-only, read-only crash report console.
/// Database RLS remains the source of authorization.
class AdminCrashReportsScreen extends ConsumerStatefulWidget {
  const AdminCrashReportsScreen({super.key});

  @override
  ConsumerState<AdminCrashReportsScreen> createState() =>
      _AdminCrashReportsScreenState();
}

class _AdminCrashReportsScreenState
    extends ConsumerState<AdminCrashReportsScreen> {
  static const int _pageSize = 50;
  static const String _columns =
      'id,timestamp,error,reason,fatal,stack_trace,app_version,platform,breadcrumbs,created_at';

  final List<Map<String, dynamic>> _reports = [];
  bool _loading = false;
  bool _hasMore = true;
  String? _error;
  bool? _fatalFilter;
  String _platformFilter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadReports(reset: true));
  }

  Future<void> _loadReports({bool reset = false}) async {
    if (_loading || (!reset && !_hasMore)) return;
    final auth = ref.read(authServiceProvider);
    if (auth.user?.isAdmin != true) {
      setState(() {
        _error = 'Administrator access is required.';
        _loading = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      if (reset) {
        _reports.clear();
        _hasMore = true;
      }
    });

    try {
      dynamic query = Supabase.instance.client
          .from('app_crash_logs')
          .select(_columns);
      if (_fatalFilter != null) {
        query = query.eq('fatal', _fatalFilter!);
      }
      if (_platformFilter != 'all') {
        query = query.eq('platform', _platformFilter);
      }

      final offset = reset ? 0 : _reports.length;
      final rows = await query
          .order('timestamp', ascending: false)
          .range(offset, offset + _pageSize - 1);

      if (!mounted) return;
      final page = List<Map<String, dynamic>>.from(rows);
      setState(() {
        _reports.addAll(page);
        _hasMore = page.length == _pageSize;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  void _applyFilters({bool? fatal, String? platform}) {
    setState(() {
      if (fatal != null || _fatalFilter != null) _fatalFilter = fatal;
      if (platform != null) _platformFilter = platform;
    });
    _loadReports(reset: true);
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
            ),title: const Text('Crash reports')),
        body: const Center(child: Text('Administrator access is required.')),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Crash reports'),
        actions: [
          IconButton(
            tooltip: 'Refresh reports',
            onPressed: _loading ? null : () => _loadReports(reset: true),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _loadReports(reset: true),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(2, 8, 2, 20),
          children: [
            Text(
              'APP HEALTH',
              style: theme.textTheme.labelSmall?.copyWith(
                letterSpacing: 1.1,
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FilterChip(
                  label: 'All',
                  selected: _fatalFilter == null,
                  onSelected: () => _applyFilters(fatal: null),
                ),
                _FilterChip(
                  label: 'Fatal',
                  selected: _fatalFilter == true,
                  onSelected: () => _applyFilters(fatal: true),
                ),
                _FilterChip(
                  label: 'Non-fatal',
                  selected: _fatalFilter == false,
                  onSelected: () => _applyFilters(fatal: false),
                ),
                DropdownButton<String>(
                  value: _platformFilter,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All platforms')),
                    DropdownMenuItem(value: 'android', child: Text('Android')),
                    DropdownMenuItem(value: 'ios', child: Text('iOS')),
                    DropdownMenuItem(value: 'web', child: Text('Web')),
                    DropdownMenuItem(value: 'linux', child: Text('Linux')),
                    DropdownMenuItem(value: 'windows', child: Text('Windows')),
                    DropdownMenuItem(value: 'macos', child: Text('macOS')),
                  ],
                  onChanged: _loading
                      ? null
                      : (value) {
                          if (value != null) _applyFilters(platform: value);
                        },
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  '${_reports.length} loaded',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                if (_loading)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (_error != null)
              _MessagePanel(
                icon: Icons.error_outline_rounded,
                message: _error!,
                isError: true,
                onRetry: () => _loadReports(reset: true),
              )
            else if (!_loading && _reports.isEmpty)
              const _MessagePanel(
                icon: Icons.health_and_safety_outlined,
                message: 'No crash reports match these filters.',
              )
            else
              ..._reports.map((report) => _CrashReportTile(
                    report: report,
                    onTap: () => _showDetails(context, report),
                  )),
            if (_hasMore && _reports.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: OutlinedButton.icon(
                  onPressed: _loading ? null : () => _loadReports(),
                  icon: const Icon(Icons.expand_more_rounded),
                  label: const Text('Load older reports'),
                ),
              ),
            const SizedBox(height: 16),
            Text(
              'Reports are read-only here. Stack traces and breadcrumbs may contain diagnostic data; restrict access to trusted administrators.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDetails(BuildContext context, Map<String, dynamic> report) {
    final theme = Theme.of(context);
    final breadcrumbs = report['breadcrumbs'];
    final breadcrumbText = breadcrumbs is List
        ? breadcrumbs.map((item) => item.toString()).join('\n')
        : '';
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            Icon(
              report['fatal'] == true
                  ? Icons.warning_amber_rounded
                  : Icons.info_outline_rounded,
              color: report['fatal'] == true
                  ? theme.colorScheme.error
                  : theme.colorScheme.primary,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(report['fatal'] == true ? 'Fatal report' : 'Non-fatal report')),
          ],
        ),
        content: SizedBox(
          width: (MediaQuery.sizeOf(dialogContext).width - 80).clamp(180.0, 620.0).toDouble(),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _DetailLine(label: 'Time', value: _formatTime(report['timestamp'])),
                _DetailLine(label: 'Platform', value: report['platform']?.toString() ?? 'Unknown'),
                _DetailLine(label: 'App version', value: report['app_version']?.toString() ?? 'Unknown'),
                _DetailLine(label: 'Reason', value: report['reason']?.toString() ?? ''),
                const SizedBox(height: 12),
                const Text('Error', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 5),
                SelectableText(report['error']?.toString() ?? ''),
                if ((report['stack_trace']?.toString() ?? '').isNotEmpty) ...[
                  const SizedBox(height: 14),
                  const Text('Stack trace', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 5),
                  SelectableText(
                    report['stack_trace'].toString(),
                    style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
                  ),
                ],
                if (breadcrumbText.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  const Text('Breadcrumbs', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 5),
                  SelectableText(
                    breadcrumbText,
                    style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  String _formatTime(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (date == null) return 'Unknown';
    return MaterialLocalizations.of(context).formatFullDate(date) +
        ' · ' +
        MaterialLocalizations.of(context).formatTimeOfDay(
          TimeOfDay.fromDateTime(date),
        );
  }
}

class _CrashReportTile extends StatelessWidget {
  const _CrashReportTile({required this.report, required this.onTap});

  final Map<String, dynamic> report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fatal = report['fatal'] == true;
    final timestamp = DateTime.tryParse(report['timestamp']?.toString() ?? '');
    return MudayGlassSurface(
      margin: const EdgeInsets.only(bottom: 9),
      padding: EdgeInsets.zero,
      borderRadius: 16,
      blur: 8,
      tintOpacity: 0.94,
      borderOpacity: 0.42,
      shadow: false,
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: fatal
              ? theme.colorScheme.errorContainer
              : theme.colorScheme.surfaceContainerHighest,
          child: Icon(
            fatal ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
            color: fatal ? theme.colorScheme.error : theme.colorScheme.onSurfaceVariant,
          ),
        ),
        title: Text(
          report['reason']?.toString().trim().isNotEmpty == true
              ? report['reason'].toString()
              : 'Application error',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${report['platform'] ?? 'Unknown'} · ${report['app_version'] ?? 'Unknown'} · ${timestamp?.toLocal() ?? 'Unknown time'}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) => ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onSelected(),
      );
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 105,
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            Expanded(child: SelectableText(value)),
          ],
        ),
      );
}

class _MessagePanel extends StatelessWidget {
  const _MessagePanel({
    required this.icon,
    required this.message,
    this.isError = false,
    this.onRetry,
  });

  final IconData icon;
  final String message;
  final bool isError;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 12),
      child: Column(
        children: [
          Icon(
            icon,
            size: 38,
            color: isError ? theme.colorScheme.error : theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 10),
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ],
      ),
    );
  }
}
