import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/auth/presentation/widgets/auth_gate.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/admin/services/seller_approval_service.dart';

/// Admin queue for reviewing and managing self-registered seller accounts.
class AdminSellerApprovalsScreen extends ConsumerStatefulWidget {
  const AdminSellerApprovalsScreen({super.key});

  @override
  ConsumerState<AdminSellerApprovalsScreen> createState() =>
      _AdminSellerApprovalsScreenState();
}

class _AdminSellerApprovalsScreenState
    extends ConsumerState<AdminSellerApprovalsScreen> {
  final SellerApprovalService _service = SellerApprovalService();
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _applications = [];
  bool _isLoading = true;
  String? _error;
  String _filter = 'pending';
  String _search = '';
  String? _updatingSellerId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadApplications());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadApplications() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final applications = await _service.fetchApplications();
      if (!mounted) return;
      setState(() {
        _applications = applications;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _isLoading = false;
      });
    }
  }

  Map<String, dynamic> _profile(Map<String, dynamic> application) {
    final raw = application['profile'];
    if (raw is Map) return Map<String, dynamic>.from(raw);
    if (raw is List && raw.isNotEmpty && raw.first is Map) {
      return Map<String, dynamic>.from(raw.first as Map);
    }
    return const {};
  }

  String _status(Map<String, dynamic> application) =>
      (application['approval_status'] ?? 'pending').toString().toLowerCase();

  List<Map<String, dynamic>> get _filteredApplications {
    final query = _search.trim().toLowerCase();
    return _applications.where((application) {
      final status = _status(application);
      final profile = _profile(application);
      final rawAddress = application['business_address'];
      final city = rawAddress is Map
          ? rawAddress['city']?.toString() ?? ''
          : '';
      final matchesStatus = _filter == 'all' || status == _filter;
      final searchable = [
        profile['name']?.toString() ?? '',
        profile['display_name']?.toString() ?? '',
        profile['email']?.toString() ?? '',
        profile['phone_number']?.toString() ?? '',
        application['shop_name']?.toString() ?? '',
        application['business_name']?.toString() ?? '',
        application['business_category']?.toString() ?? '',
        city,
      ].join(' ').toLowerCase();
      return matchesStatus && (query.isEmpty || searchable.contains(query));
    }).toList(growable: false);
  }

  int _count(String status) =>
      _applications.where((item) => _status(item) == status).length;

  Future<void> _confirmStatusChange(
    Map<String, dynamic> application,
    String nextStatus,
  ) async {
    final shopName = application['shop_name']?.toString().trim().isNotEmpty == true
        ? application['shop_name'].toString()
        : 'this seller';
    final isApprove = nextStatus == 'approved';
    final isReopen = nextStatus == 'pending';
    final title = isApprove
        ? 'Approve seller application?'
        : isReopen
            ? 'Reopen seller review?'
            : 'Reject seller application?';
    final message = isApprove
        ? 'Approve ' + shopName + '? The seller will become visible in the marketplace and receive verified-seller status.'
        : isReopen
            ? 'Move ' + shopName + ' back to pending review? The seller will no longer appear in the approved seller directory until reviewed again.'
            : 'Reject ' + shopName + '? The seller will not appear in the approved seller directory.';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: isApprove
                ? null
                : FilledButton.styleFrom(
                    backgroundColor: isReopen
                        ? Theme.of(context).colorScheme.primary
                        : AppDesignSystem.error,
                  ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              isApprove ? 'Approve' : isReopen ? 'Reopen review' : 'Reject',
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final sellerId = application['id']?.toString() ?? '';
    setState(() => _updatingSellerId = sellerId);
    try {
      await _service.updateApplicationStatus(
        sellerId: sellerId,
        status: nextStatus,
      );
      await _loadApplications();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isApprove
                ? 'Seller application approved.'
                : isReopen
                    ? 'Seller application returned to pending review.'
                    : 'Seller application rejected.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not update seller application: ' + error.toString()),
          backgroundColor: AppDesignSystem.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _updatingSellerId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authServiceProvider);
    if (authState.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (authState.user == null || !authState.user!.isAdmin) {
      return const AuthGate(
        message: 'Administrator access is required to review seller applications.',
        child: SizedBox.shrink(),
      );
    }

    final theme = Theme.of(context);
    final isDesktop = WebLayout.isDesktopWeb(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 20,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Seller approvals',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.35,
              ),
            ),
            Text(
              'Review applications and manage seller access',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh applications',
            onPressed: _isLoading ? null : _loadApplications,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: RefreshIndicator(
            onRefresh: _loadApplications,
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                isDesktop ? 12 : 2,
                20,
                isDesktop ? 12 : 2,
                36,
              ),
              children: [
                _buildIntroCard(context),
                const SizedBox(height: 16),
                _buildSummary(context),
                const SizedBox(height: 22),
                _buildSearch(context),
                const SizedBox(height: 12),
                _buildFilters(context),
                const SizedBox(height: 18),
                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 72),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_error != null)
                  _buildErrorState(context)
                else if (_filteredApplications.isEmpty)
                  _buildEmptyState(context)
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cardWidth = constraints.maxWidth >= 760
                          ? (constraints.maxWidth - 14) / 2
                          : constraints.maxWidth;
                      return Wrap(
                        spacing: 14,
                        runSpacing: 14,
                        children: _filteredApplications
                            .map(
                              (application) => SizedBox(
                                width: cardWidth,
                                child: _buildApplicationCard(
                                  context,
                                  application,
                                ),
                              ),
                            )
                            .toList(),
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIntroCard(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: AppDesignSystem.shadow.withValues(alpha: 0.045),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showQueueCount = constraints.maxWidth >= 520;
          return Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppDesignSystem.warmGold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  Icons.storefront_rounded,
                  color: AppDesignSystem.warmGold,
                  size: 23,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Seller application review',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Verify business details before granting marketplace access.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              if (showQueueCount) ...[
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppDesignSystem.warmGold.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _count('pending').toString(),
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: AppDesignSystem.warmGold,
                          fontWeight: FontWeight.w800,
                          height: 1,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'AWAITING REVIEW',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildSummary(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Three narrow metrics in one row are difficult to scan on phones.
        // Keep the desktop dashboard compact, use two columns on phones and
        // tablets, and fall back to a single column on very narrow viewports.
        const spacing = 10.0;
        final columns = constraints.maxWidth >= 600
            ? 3
            : constraints.maxWidth >= 340
                ? 2
                : 1;
        final cardWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            SizedBox(
              width: cardWidth,
              child: _buildMetric(
                context,
                'Pending',
                _count('pending'),
                AppDesignSystem.warning,
                Icons.schedule_rounded,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _buildMetric(
                context,
                'Approved',
                _count('approved'),
                AppDesignSystem.success,
                Icons.verified_rounded,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _buildMetric(
                context,
                'Rejected',
                _count('rejected'),
                AppDesignSystem.error,
                Icons.block_rounded,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMetric(
    BuildContext context,
    String label,
    int value,
    Color accent,
    IconData icon,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      container: true,
      label: '$label: $value',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value.toString(),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w800,
                        height: 1.05,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 16, color: accent),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearch(BuildContext context) {
    final theme = Theme.of(context);
    return TextField(
      controller: _searchController,
      onChanged: (value) => setState(() => _search = value),
      decoration: InputDecoration(
        hintText: 'Search seller, shop, email, category or city',
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: _search.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                onPressed: () {
                  _searchController.clear();
                  setState(() => _search = '');
                },
                icon: const Icon(Icons.close_rounded),
              ),
        filled: true,
        fillColor: theme.colorScheme.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
    );
  }

  Widget _buildFilters(BuildContext context) {
    const filters = [
      ('pending', 'Pending'),
      ('approved', 'Approved'),
      ('rejected', 'Rejected'),
      ('all', 'All applications'),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final selected = _filter == filter.$1;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(filter.$2),
              selected: selected,
              onSelected: (_) => setState(() => _filter = filter.$1),
              showCheckmark: false,
              selectedColor: AppDesignSystem.warmGold.withValues(alpha: 0.17),
              side: BorderSide(
                color: selected
                    ? AppDesignSystem.warmGold.withValues(alpha: 0.55)
                    : Theme.of(context).colorScheme.outlineVariant,
              ),
              labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: selected
                    ? AppDesignSystem.warmGold
                    : Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildApplicationCard(
    BuildContext context,
    Map<String, dynamic> application,
  ) {
    final theme = Theme.of(context);
    final profile = _profile(application);
    final status = _status(application);
    final shopName = application['shop_name']?.toString() ?? 'Unnamed shop';
    final businessName = application['business_name']?.toString() ?? shopName;
    final applicantName = profile['name']?.toString() ??
        profile['display_name']?.toString() ?? 'Seller applicant';
    final email = profile['email']?.toString() ?? 'No email provided';
    final rawAddress = application['business_address'];
    final city = rawAddress is Map ? rawAddress['city']?.toString() ?? '' : '';
    final category = application['business_category']?.toString() ?? 'Uncategorised';
    final isUpdating = _updatingSellerId == application['id']?.toString();

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: () => _showApplicationDetails(context, application),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppDesignSystem.warmGold.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.store_mall_directory_outlined,
                      color: AppDesignSystem.warmGold,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          shopName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          businessName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _statusBadge(context, status),
                ],
              ),
              const SizedBox(height: 15),
              _detailLine(context, Icons.person_outline, applicantName),
              const SizedBox(height: 7),
              _detailLine(context, Icons.email_outlined, email),
              const SizedBox(height: 7),
              _detailLine(
                context,
                Icons.category_outlined,
                city.isEmpty ? category : category + ' · ' + city,
              ),
              const SizedBox(height: 15),
              Row(
                children: [
                  TextButton(
                    onPressed: () => _showApplicationDetails(context, application),
                    child: const Text('Review details'),
                  ),
                  const Spacer(),
                  if (status == 'pending')
                    FilledButton.tonal(
                      onPressed: isUpdating
                          ? null
                          : () => _confirmStatusChange(application, 'approved'),
                      child: isUpdating
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Approve'),
                    )
                  else
                    Text(
                      'Updated ' + _formatDate(application['updated_at'] ?? application['created_at']),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailLine(BuildContext context, IconData icon, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  Widget _statusBadge(BuildContext context, String status) {
    final color = switch (status) {
      'approved' => AppDesignSystem.success,
      'rejected' => AppDesignSystem.error,
      _ => AppDesignSystem.warning,
    };
    final label = status.isEmpty
        ? 'Pending'
        : status[0].toUpperCase() + status.substring(1);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  void _showApplicationDetails(
    BuildContext context,
    Map<String, dynamic> application,
  ) {
    final profile = _profile(application);
    final status = _status(application);
    final rawAddress = application['business_address'];
    final address = rawAddress is Map
        ? Map<String, dynamic>.from(rawAddress)
        : <String, dynamic>{};
    final rawSocial = application['social_media'];
    final social = rawSocial is Map
        ? Map<String, dynamic>.from(rawSocial)
        : <String, dynamic>{};
    final images = (application['business_images'] as List? ?? const [])
        .map((item) => item.toString())
        .where((item) => item.isNotEmpty)
        .toList();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetContext).size.height * 0.9,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          application['shop_name']?.toString() ?? 'Seller application',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      _statusBadge(sheetContext, status),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    application['business_name']?.toString() ?? '',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _detailSection(sheetContext, 'Applicant', [
                    _infoRow(sheetContext, 'Name', profile['name']?.toString() ?? profile['display_name']?.toString() ?? '—'),
                    _infoRow(sheetContext, 'Email', profile['email']?.toString() ?? '—'),
                    _infoRow(sheetContext, 'Phone', profile['phone_number']?.toString() ?? address['phone']?.toString() ?? '—'),
                    _infoRow(sheetContext, 'Submitted', _formatDate(application['created_at'])),
                  ]),
                  _detailSection(sheetContext, 'Business profile', [
                    _infoRow(sheetContext, 'Category', application['business_category']?.toString() ?? '—'),
                    _infoRow(sheetContext, 'Business type', application['business_type']?.toString() ?? '—'),
                    _infoRow(sheetContext, 'Established', application['established_year']?.toString() ?? '—'),
                    _infoRow(sheetContext, 'Street', address['street']?.toString() ?? '—'),
                    _infoRow(sheetContext, 'City', address['city']?.toString() ?? '—'),
                    _infoRow(sheetContext, 'Region', address['region']?.toString() ?? '—'),
                    _infoRow(sheetContext, 'Website', application['website']?.toString() ?? '—'),
                  ]),
                  if ((application['business_description']?.toString() ?? '').trim().isNotEmpty) ...[
                    Text('Business description', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Text(application['business_description'].toString(), style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
                    const SizedBox(height: 18),
                  ],
                  if ((application['specialties'] as List? ?? const []).isNotEmpty) ...[
                    Text('Specialties', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: (application['specialties'] as List)
                          .map((item) => Chip(
                                label: Text(item.toString()),
                                visualDensity: VisualDensity.compact,
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (social.values.any((value) => value != null && value.toString().trim().isNotEmpty)) ...[
                    Text('Social links', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    ...social.entries
                        .where((entry) => entry.value != null && entry.value.toString().trim().isNotEmpty)
                        .map((entry) => _infoRow(sheetContext, entry.key, entry.value.toString())),
                    const SizedBox(height: 16),
                  ],
                  if (images.isNotEmpty) ...[
                    Text('Business images', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 9),
                    SizedBox(
                      height: 116,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: images.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 9),
                        itemBuilder: (context, index) => ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            images[index],
                            width: 142,
                            height: 116,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 142,
                              color: theme.colorScheme.surfaceContainerHighest,
                              child: const Icon(Icons.broken_image_outlined),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                  const SizedBox(height: 10),
                  if (status == 'pending')
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.of(sheetContext).pop();
                              _confirmStatusChange(application, 'rejected');
                            },
                            icon: const Icon(Icons.close_rounded),
                            label: const Text('Reject'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppDesignSystem.error,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () {
                              Navigator.of(sheetContext).pop();
                              _confirmStatusChange(application, 'approved');
                            },
                            icon: const Icon(Icons.check_rounded),
                            label: const Text('Approve seller'),
                          ),
                        ),
                      ],
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _confirmStatusChange(application, 'pending');
                        },
                        icon: const Icon(Icons.restart_alt_rounded),
                        label: const Text('Reopen review'),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _detailSection(
    BuildContext context,
    String title,
    List<Widget> children,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  Widget _infoRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 94,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 24),
      child: Column(
        children: [
          Icon(Icons.cloud_off_outlined, size: 42, color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(
            'Could not load seller applications',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            _error ?? 'Please try again.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.tonal(
            onPressed: _loadApplications,
            child: const Text('Try again'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    final message = _search.isNotEmpty
        ? 'No applications match your search.'
        : _filter == 'pending'
            ? 'There are no seller applications waiting for review.'
            : 'No ' + (_filter == 'all' ? '' : _filter + ' ') + 'seller applications found.';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 52),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(Icons.inbox_outlined, size: 42, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(
            'Nothing to review',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(dynamic raw) {
    if (raw == null) return '—';
    final parsed = DateTime.tryParse(raw.toString());
    if (parsed == null) return '—';
    final local = parsed.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return day + '/' + month + '/' + local.year.toString();
  }
}
