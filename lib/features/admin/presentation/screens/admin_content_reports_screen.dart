import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/core/design/muday_glass_surface.dart';
import 'package:zemen/features/auth/services/auth_service.dart';

/// Administrator review queue for user-submitted content reports.
/// All reads and updates are additionally enforced by database RLS.
class AdminContentReportsScreen extends ConsumerStatefulWidget {
  const AdminContentReportsScreen({super.key});

  @override
  ConsumerState<AdminContentReportsScreen> createState() =>
      _AdminContentReportsScreenState();
}

class _AdminContentReportsScreenState
    extends ConsumerState<AdminContentReportsScreen> {
  static const int _pageSize = 40;
  static const String _columns =
      'id,reporter_id,target_id,content_type,reason,reason_display,details,status,reviewed_by,reviewed_at,admin_notes,created_at';

  final List<Map<String, dynamic>> _reports = [];
  String _filter = 'pending_review';
  bool _loading = false;
  bool _hasMore = true;
  String? _error;
  int _requestGeneration = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load(reset: true));
  }

  Future<void> _load({bool reset = false}) async {
    if (!reset && (_loading || !_hasMore)) return;
    final adminUserId = ref.read(authServiceProvider).user?.id;
    if (ref.read(authServiceProvider).user?.isAdmin != true || adminUserId == null) {
      setState(() => _error = 'Administrator access is required.');
      return;
    }
    if (reset) _requestGeneration++;
    final requestGeneration = _requestGeneration;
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
          .from('content_reports')
          .select(_columns);
      if (_filter != 'all') query = query.eq('status', _filter);
      final offset = reset ? 0 : _reports.length;
      final rows = await query
          .order('created_at', ascending: false)
          .range(offset, offset + _pageSize - 1);
      if (!mounted ||
          requestGeneration != _requestGeneration ||
          ref.read(authServiceProvider).user?.id != adminUserId) return;
      final page = List<Map<String, dynamic>>.from(rows);
      setState(() {
        _reports.addAll(page);
        _hasMore = page.length == _pageSize;
        _loading = false;
      });
    } catch (error) {
      if (!mounted ||
          requestGeneration != _requestGeneration ||
          ref.read(authServiceProvider).user?.id != adminUserId) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _review(Map<String, dynamic> report) async {
    final id = report['id']?.toString() ?? '';
    if (id.isEmpty) return;
    final notesController = TextEditingController(
      text: report['admin_notes']?.toString() ?? '',
    );
    var nextStatus = report['status']?.toString() ?? 'pending_review';
    var saving = false;
    String? dialogError;

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Review content report'),
          content: SizedBox(
            width: (MediaQuery.sizeOf(context).width - 80)
                .clamp(180.0, 560.0)
                .toDouble(),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ReportDetail(label: 'Content type', value: report['content_type']?.toString() ?? ''),
                  _ReportDetail(label: 'Target ID', value: report['target_id']?.toString() ?? ''),
                  _ReportDetail(label: 'Reason', value: report['reason_display']?.toString() ?? report['reason']?.toString() ?? ''),
                  _ReportDetail(label: 'Submitted', value: report['created_at']?.toString() ?? ''),
                  if ((report['details']?.toString() ?? '').isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Text('Reporter details', style: TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 5),
                    SelectableText(report['details'].toString()),
                  ],
                  const SizedBox(height: 18),
                  DropdownButtonFormField<String>(
                    value: nextStatus,
                    decoration: const InputDecoration(
                      labelText: 'Review outcome',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'pending_review', child: Text('Pending review')),
                      DropdownMenuItem(value: 'resolved', child: Text('Resolved')),
                      DropdownMenuItem(value: 'dismissed', child: Text('Dismissed')),
                    ],
                    onChanged: saving ? null : (value) {
                      if (value != null) setDialogState(() => nextStatus = value);
                    },
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: notesController,
                    enabled: !saving,
                    maxLines: 4,
                    maxLength: 5000,
                    decoration: const InputDecoration(
                      labelText: 'Internal admin notes',
                      hintText: 'Record the moderation decision or follow-up...',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                  ),
                  if (dialogError != null) ...[
                    const SizedBox(height: 8),
                    Text(dialogError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving ? null : () async {
                setDialogState(() {
                  saving = true;
                  dialogError = null;
                });
                try {
                  final userId = Supabase.instance.client.auth.currentUser?.id;
                  if (userId == null) throw StateError('Administrator session expired.');
                  final payload = <String, dynamic>{
                    'status': nextStatus,
                    'admin_notes': notesController.text.trim().isEmpty
                        ? null
                        : notesController.text.trim(),
                    'reviewed_by': nextStatus == 'pending_review' ? null : userId,
                    'reviewed_at': nextStatus == 'pending_review'
                        ? null
                        : DateTime.now().toUtc().toIso8601String(),
                    'updated_at': DateTime.now().toUtc().toIso8601String(),
                  };
                  final updated = await Supabase.instance.client
                      .from('content_reports')
                      .update(payload)
                      .eq('id', id)
                      .select('id')
                      .maybeSingle();
                  if (updated == null) {
                    throw StateError('The report was not updated. Verify administrator access.');
                  }
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop({
                      'status': nextStatus,
                    });
                  }
                } catch (error) {
                  setDialogState(() {
                    saving = false;
                    dialogError = error.toString();
                  });
                }
              },
              child: saving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Save review'),
            ),
          ],
        ),
      ),
    );
    notesController.dispose();
    if (result == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Report marked ${_statusLabel(result['status'] ?? '')}.')),
    );
    await _load(reset: true);
  }

  String _statusLabel(String value) => switch (value) {
    'resolved' => 'resolved',
    'dismissed' => 'dismissed',
    _ => 'pending review',
  };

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
            ),title: const Text('Content moderation')),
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
        title: const Text('Content moderation'),
        actions: [
          IconButton(
            tooltip: 'Refresh reports',
            onPressed: _loading ? null : () => _load(reset: true),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _load(reset: true),
        child: ListView(
          padding: EdgeInsets.fromLTRB(2, 8, 2, 20),
          children: [
            Text(
              'REPORT REVIEW QUEUE',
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
                _ReportFilter(label: 'Pending', value: 'pending_review', selected: _filter, onTap: _changeFilter),
                _ReportFilter(label: 'Resolved', value: 'resolved', selected: _filter, onTap: _changeFilter),
                _ReportFilter(label: 'Dismissed', value: 'dismissed', selected: _filter, onTap: _changeFilter),
                _ReportFilter(label: 'All', value: 'all', selected: _filter, onTap: _changeFilter),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text('${_reports.length} loaded', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                const Spacer(),
                if (_loading) const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
              ],
            ),
            const SizedBox(height: 8),
            if (_error != null)
              _ReportMessage(message: _error!, onRetry: () => _load(reset: true))
            else if (!_loading && _reports.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 42),
                child: Center(child: Text('No reports in this queue.')),
              )
            else
              ..._reports.map((report) => MudayGlassSurface(
                    margin: const EdgeInsets.only(bottom: 9),
                    padding: EdgeInsets.zero,
                    borderRadius: 16,
                    blur: 8,
                    tintOpacity: 0.94,
                    borderOpacity: 0.42,
                    shadow: false,
                    child: ListTile(
                      onTap: () => _review(report),
                      leading: CircleAvatar(
                        backgroundColor: theme.colorScheme.secondaryContainer,
                        child: Icon(Icons.flag_outlined, color: theme.colorScheme.onSecondaryContainer),
                      ),
                      title: Text(
                        report['reason_display']?.toString() ?? report['reason']?.toString() ?? 'Content report',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${report['content_type'] ?? 'content'} · ${report['status'] ?? 'pending_review'} · ${report['created_at'] ?? ''}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                    ),
                  )),
            if (_hasMore && _reports.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: OutlinedButton.icon(
                  onPressed: _loading ? null : () => _load(),
                  icon: const Icon(Icons.expand_more_rounded),
                  label: const Text('Load older reports'),
                ),
              ),
            const SizedBox(height: 16),
            Text(
              'Review actions are recorded in the platform audit trail. Admin notes are internal and limited to 5,000 characters.',
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  void _changeFilter(String value) {
    if (_filter == value) return;
    setState(() => _filter = value);
    _load(reset: true);
  }
}

class _ReportFilter extends StatelessWidget {
  const _ReportFilter({
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String value;
  final String selected;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) => ChoiceChip(
        label: Text(label),
        selected: selected == value,
        onSelected: (_) => onTap(value),
      );
}

class _ReportDetail extends StatelessWidget {
  const _ReportDetail({required this.label, required this.value});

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
                style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            Expanded(child: SelectableText(value)),
          ],
        ),
      );
}

class _ReportMessage extends StatelessWidget {
  const _ReportMessage({required this.message, required this.onRetry});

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
