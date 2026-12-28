import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/core/design/muday_glass_surface.dart';
import 'package:zemen/features/auth/services/auth_service.dart';

/// Read-only administrator console for platform audit events.
class AdminAuditTrailScreen extends ConsumerStatefulWidget {
  const AdminAuditTrailScreen({super.key});

  @override
  ConsumerState<AdminAuditTrailScreen> createState() =>
      _AdminAuditTrailScreenState();
}

class _AdminAuditTrailScreenState extends ConsumerState<AdminAuditTrailScreen> {
  static const int _pageSize = 50;
  static const String _columns =
      'id,actor_id,actor_role,action,entity_table,entity_id,changed_fields,metadata,created_at';

  final List<Map<String, dynamic>> _events = [];
  bool _loading = false;
  bool _hasMore = true;
  String? _error;
  String _entityFilter = 'all';
  String _actionFilter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadEvents(reset: true));
  }

  Future<void> _loadEvents({bool reset = false}) async {
    if (_loading || (!reset && !_hasMore)) return;
    if (ref.read(authServiceProvider).user?.isAdmin != true) {
      setState(() => _error = 'Administrator access is required.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      if (reset) {
        _events.clear();
        _hasMore = true;
      }
    });

    try {
      dynamic query = Supabase.instance.client
          .from('platform_audit_logs')
          .select(_columns);
      if (_entityFilter != 'all') {
        query = query.eq('entity_table', _entityFilter);
      }
      if (_actionFilter != 'all') {
        query = query.eq('action', _actionFilter.toUpperCase());
      }
      final offset = reset ? 0 : _events.length;
      final rows = await query
          .order('created_at', ascending: false)
          .range(offset, offset + _pageSize - 1);
      if (!mounted) return;
      final page = List<Map<String, dynamic>>.from(rows);
      setState(() {
        _events.addAll(page);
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

  void _changeFilters({String? entity, String? action}) {
    setState(() {
      if (entity != null) _entityFilter = entity;
      if (action != null) _actionFilter = action;
    });
    _loadEvents(reset: true);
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
            ),title: const Text('Audit trail')),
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
        title: const Text('Audit trail'),
        actions: [
          IconButton(
            tooltip: 'Refresh audit events',
            onPressed: _loading ? null : () => _loadEvents(reset: true),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _loadEvents(reset: true),
        child: ListView(
          padding: EdgeInsets.fromLTRB(2, 8, 2, 20),
          children: [
            Text(
              'PLATFORM ACTIVITY',
              style: theme.textTheme.labelSmall?.copyWith(
                letterSpacing: 1.1,
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                DropdownButton<String>(
                  value: _entityFilter,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All entities')),
                    DropdownMenuItem(value: 'profiles', child: Text('Profiles')),
                    DropdownMenuItem(value: 'sellers', child: Text('Sellers')),
                    DropdownMenuItem(value: 'products', child: Text('Products')),
                    DropdownMenuItem(value: 'orders', child: Text('Orders')),
                    DropdownMenuItem(value: 'app_settings', child: Text('Settings')),
                    DropdownMenuItem(value: 'content_reports', child: Text('Reports')),
                  ],
                  onChanged: _loading
                      ? null
                      : (value) {
                          if (value != null) _changeFilters(entity: value);
                        },
                ),
                DropdownButton<String>(
                  value: _actionFilter,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All actions')),
                    DropdownMenuItem(value: 'insert', child: Text('Insert')),
                    DropdownMenuItem(value: 'update', child: Text('Update')),
                    DropdownMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                  onChanged: _loading
                      ? null
                      : (value) {
                          if (value != null) _changeFilters(action: value);
                        },
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  '${_events.length} loaded',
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
              _AuditMessage(
                message: _error!,
                onRetry: () => _loadEvents(reset: true),
              )
            else if (!_loading && _events.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 42),
                child: Center(child: Text('No audit events match these filters.')),
              )
            else
              ..._events.map((event) => _AuditEventTile(
                    event: event,
                    onTap: () => _showDetails(context, event),
                  )),
            if (_hasMore && _events.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: OutlinedButton.icon(
                  onPressed: _loading ? null : () => _loadEvents(),
                  icon: const Icon(Icons.expand_more_rounded),
                  label: const Text('Load older events'),
                ),
              ),
            const SizedBox(height: 16),
            Text(
              'Audit records are read-only and contain actor identifiers, affected entities, changed field names and event metadata. Row values are not displayed.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDetails(BuildContext context, Map<String, dynamic> event) {
    final fields = event['changed_fields'];
    final metadata = event['metadata'];
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('${event['action']} · ${event['entity_table']}'),
        content: SizedBox(
          width: (MediaQuery.sizeOf(dialogContext).width - 80).clamp(180.0, 560.0).toDouble(),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _AuditDetail(label: 'Time', value: event['created_at']?.toString() ?? ''),
                _AuditDetail(label: 'Actor role', value: event['actor_role']?.toString() ?? ''),
                _AuditDetail(label: 'Actor ID', value: event['actor_id']?.toString() ?? 'System'),
                _AuditDetail(label: 'Entity ID', value: event['entity_id']?.toString() ?? ''),
                const SizedBox(height: 12),
                const Text('Changed fields', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 5),
                SelectableText(fields is List ? fields.join(', ') : ''),
                const SizedBox(height: 12),
                const Text('Event metadata', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 5),
                SelectableText(metadata?.toString() ?? '{}'),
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
}

class _AuditEventTile extends StatelessWidget {
  const _AuditEventTile({required this.event, required this.onTap});

  final Map<String, dynamic> event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final action = event['action']?.toString().toUpperCase() ?? 'EVENT';
    final color = switch (action) {
      'DELETE' => theme.colorScheme.error,
      'INSERT' => theme.colorScheme.primary,
      _ => theme.colorScheme.tertiary,
    };
    return MudayGlassSurface(
      margin: const EdgeInsets.only(bottom: 8),
      padding: EdgeInsets.zero,
      borderRadius: 16,
      blur: 8,
      tintOpacity: 0.94,
      borderOpacity: 0.42,
      shadow: false,
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(Icons.history_rounded, color: color),
        ),
        title: Text(
          '$action · ${event['entity_table'] ?? 'record'}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${event['actor_role'] ?? 'unknown'} · ${event['created_at'] ?? ''}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}

class _AuditDetail extends StatelessWidget {
  const _AuditDetail({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: MediaQuery.sizeOf(context).width < 400 ? 84 : 100,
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

class _AuditMessage extends StatelessWidget {
  const _AuditMessage({required this.message, required this.onRetry});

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
