import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/services/data_preloader.dart';
import 'package:zemen/features/auth/presentation/widgets/auth_gate.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/profile/data/models/user.dart';
import 'package:zemen/shared/providers/navigation_providers.dart';
import 'package:zemen/core/web/web_layout_utils.dart';

final logger = Logger();

enum UserRoleFilter { all, seller, buyer }

enum BuyerPaymentFilter { all, paid, unpaid }

/// Admin screen for managing users, roles, and registration payment status.
class AdminUserManagement extends ConsumerStatefulWidget {
  const AdminUserManagement({super.key});

  @override
  ConsumerState<AdminUserManagement> createState() =>
      _AdminUserManagementState();
}

class _AdminUserManagementState extends ConsumerState<AdminUserManagement> {
  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = false;
  String? _error;
  String _searchQuery = '';
  UserRoleFilter _roleFilter = UserRoleFilter.all;
  BuyerPaymentFilter _paymentFilter = BuyerPaymentFilter.all;
  List<User> _users = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadUsers();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final authState = ref.read(authServiceProvider);
      if (authState.isLoading) {
        await Future.delayed(const Duration(milliseconds: 200));
      }

      final authService = ref.read(authServiceProvider.notifier);
      final users = await authService.getAllUsers();

      if (!mounted) return;

      setState(() {
        _users = _sortUsers(users);
        _isLoading = false;
      });
    } catch (e) {
      logger.e('Error loading users: $e');
      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  List<User> get _filteredUsers {
    final query = _searchQuery.trim().toLowerCase();

    final filtered = _users.where((user) {
      final matchesQuery =
          query.isEmpty ||
          [
            user.name,
            user.displayName,
            user.email,
            user.phoneNumber ?? '',
            user.role,
            user.sellerProfile?['businessName']?.toString() ?? '',
            user.sellerProfile?['businessCategory']?.toString() ?? '',
          ].any((value) => value.toLowerCase().contains(query));

      final matchesRole = switch (_roleFilter) {
        UserRoleFilter.all => true,
        UserRoleFilter.seller => user.isSeller,
        UserRoleFilter.buyer => user.isBuyer,
      };

      final matchesPayment =
          _roleFilter == UserRoleFilter.buyer
              ? switch (_paymentFilter) {
                BuyerPaymentFilter.all => true,
                BuyerPaymentFilter.paid => user.registrationFeePaid,
                BuyerPaymentFilter.unpaid => !user.registrationFeePaid,
              }
              : true;

      return matchesQuery && matchesRole && matchesPayment;
    }).toList();

    return _sortUsers(filtered);
  }

  List<User> _sortUsers(Iterable<User> users) {
    final sorted = users.toList();
    sorted.sort((a, b) {
      final roleCompare = _rolePriority(a).compareTo(_rolePriority(b));
      if (roleCompare != 0) return roleCompare;

      final nameCompare = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      if (nameCompare != 0) return nameCompare;

      return a.email.toLowerCase().compareTo(b.email.toLowerCase());
    });
    return sorted;
  }

  int _rolePriority(User user) {
    switch (user.role) {
      case 'admin':
        return 0;
      case 'seller':
        return 1;
      case 'buyer':
      default:
        return 2;
    }
  }

  bool get _hasActiveFilters =>
      _searchQuery.isNotEmpty ||
      _roleFilter != UserRoleFilter.all ||
      _paymentFilter != BuyerPaymentFilter.all;

  int _countUsers(bool Function(User user) predicate) {
    return _users.where(predicate).length;
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _searchQuery = '';
      _roleFilter = UserRoleFilter.all;
      _paymentFilter = BuyerPaymentFilter.all;
    });
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authServiceProvider);

    if (authState.isLoading) {
      return Scaffold(
        backgroundColor: AppDesignSystem.backgroundVariant,
        appBar: AppBar(
          title: Text(
            'User Management',
            style: AppDesignSystem.headlineMedium,
          ),
          backgroundColor: AppDesignSystem.surface,
          foregroundColor: AppDesignSystem.onSurface,
          elevation: 0,
        ),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: AppDesignSystem.spaceMD),
              Text('Loading user data...'),
            ],
          ),
        ),
      );
    }

    if (authState.user == null || !authState.user!.isAdmin) {
      return const AuthGate(
        message: 'Admin access required to view this page',
        child: SizedBox.shrink(),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: _buildAppBar(context),
      body: SafeArea(child: WebLayout.constrain(_buildBody(context))),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return PreferredSize(
      preferredSize: const Size.fromHeight(kToolbarHeight),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.96),
              border: Border(
                bottom: BorderSide(
                  color: AppDesignSystem.warmGold.withValues(alpha: 0.18),
                  width: 1,
                ),
              ),
            ),
            child: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              title: Text(
                'User Management',
                style: AppDesignSystem.titleMedium.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w800,
                ),
              ),
              foregroundColor: Theme.of(context).colorScheme.onSurface,
              actions: [
                IconButton(
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: _loadUsers,
                  tooltip: 'Refresh users',
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert),
                  onSelected: (value) {
                    switch (value) {
                      case 'refresh':
                        _loadUsers();
                        break;
                      case 'clear_filters':
                        _clearFilters();
                        break;
                    }
                  },
                  itemBuilder:
                      (context) => [
                        const PopupMenuItem(
                          value: 'refresh',
                          child: Row(
                            children: [
                              Icon(Icons.refresh_rounded),
                              SizedBox(width: AppDesignSystem.spaceSM),
                              Text('Refresh users'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'clear_filters',
                          enabled: _hasActiveFilters,
                          child: const Row(
                            children: [
                              Icon(Icons.filter_alt_off_rounded),
                              SizedBox(width: AppDesignSystem.spaceSM),
                              Text('Clear filters'),
                            ],
                          ),
                        ),
                      ],
                ),
                const SizedBox(width: AppDesignSystem.spaceSM),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading && _users.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _users.isEmpty) return _buildErrorState();

    return RefreshIndicator(
      onRefresh: _loadUsers,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          AppDesignSystem.getResponsivePadding(context).left,
          20,
          AppDesignSystem.getResponsivePadding(context).left,
          36,
        ),
        children: [
          _buildHeaderCard(),
          const SizedBox(height: 22),
          _buildSectionLabel(context, 'OVERVIEW', 'A snapshot of marketplace accounts'),
          const SizedBox(height: 10),
          _buildSummaryCards(context),
          const SizedBox(height: 24),
          _buildSectionLabel(context, 'DIRECTORY', 'Find accounts and narrow the list'),
          const SizedBox(height: 10),
          _buildFilterCard(),
          const SizedBox(height: 22),
          _buildResultsHeader(),
          const SizedBox(height: 10),
          _buildResponsiveContent(context),
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(BuildContext context, String title, String subtitle) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w900, letterSpacing: 0.9,
          color: theme.colorScheme.onSurface,
        )),
        const SizedBox(height: 3),
        Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        )),
      ],
    );
  }

  Widget _buildResponsiveContent(BuildContext context) {
    if (_filteredUsers.isEmpty) {
      return _buildEmptyState();
    }

    if (AppDesignSystem.isXL(context) || AppDesignSystem.is2XL(context)) {
      return _buildUsersTable(context);
    }

    return Column(
      children:
          _filteredUsers
              .map(
                (user) => Padding(
                  padding: const EdgeInsets.only(bottom: AppDesignSystem.spaceMD),
                  child: _buildUserCard(user),
                ),
              )
              .toList(),
    );
  }

  Widget _buildHeaderCard() {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.28)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 430;
          final details = Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('User directory', style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800, letterSpacing: -0.5,
                  color: theme.colorScheme.onSurface,
                )),
                const SizedBox(height: 5),
                Text(
                  'Review marketplace accounts, roles, seller profiles, and buyer registration payments.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant, height: 1.45,
                  ),
                ),
              ],
            ),
          );
          final count = Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: AppDesignSystem.warmGold.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text('${_filteredUsers.length} shown',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface,
              )),
          );
          return compact
              ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    _directoryIcon(theme),
                    const SizedBox(width: 13),
                    details,
                  ]),
                  const SizedBox(height: 14),
                  Align(alignment: Alignment.centerRight, child: count),
                ])
              : Row(children: [
                  _directoryIcon(theme),
                  const SizedBox(width: 16),
                  details,
                  const SizedBox(width: 12),
                  count,
                ]);
        },
      ),
    );
  }

  Widget _directoryIcon(ThemeData theme) => Container(
    width: 50, height: 50,
    decoration: BoxDecoration(
      color: AppDesignSystem.warmGold.withValues(alpha: 0.13),
      borderRadius: BorderRadius.circular(15),
    ),
    child: Icon(Icons.manage_accounts_rounded,
      color: AppDesignSystem.warmGold, size: 26),
  );

  Widget _buildSummaryCards(BuildContext context) {
    final totalUsers = _users.length;
    final sellers = _countUsers((user) => user.isSeller);
    final buyers = _countUsers((user) => user.isBuyer);
    final paidBuyers = _countUsers(
      (user) => user.isBuyer && user.registrationFeePaid,
    );
    final unpaidBuyers = _countUsers(
      (user) => user.isBuyer && !user.registrationFeePaid,
    );

    final cards = [
      _UserStatCardData(
        label: 'Total users',
        value: totalUsers,
        icon: Icons.groups_rounded,
        color: AppDesignSystem.primary,
      ),
      _UserStatCardData(
        label: 'Sellers',
        value: sellers,
        icon: Icons.storefront_rounded,
        color: AppDesignSystem.secondary,
      ),
      _UserStatCardData(
        label: 'Buyers',
        value: buyers,
        icon: Icons.shopping_bag_outlined,
        color: AppDesignSystem.calm,
      ),
      _UserStatCardData(
        label: 'Paid buyers',
        value: paidBuyers,
        icon: Icons.verified_rounded,
        color: AppDesignSystem.success,
      ),
      _UserStatCardData(
        label: 'Unpaid buyers',
        value: unpaidBuyers,
        icon: Icons.hourglass_bottom_rounded,
        color: AppDesignSystem.warning,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final crossAxisCount = width < 600 ? 2 : width < 1000 ? 3 : 5;

        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: AppDesignSystem.spaceMD,
          mainAxisSpacing: AppDesignSystem.spaceMD,
          childAspectRatio: width < 600 ? 1.05 : 1.15,
          children: cards.map((card) => _buildSummaryCard(card)).toList(),
        );
      },
    );
  }

  Widget _buildSummaryCard(_UserStatCardData data) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.75)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(children: [
            Container(
              width: 34, height: 34,
              decoration: BoxDecoration(
                color: data.color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(data.icon, color: data.color, size: 19),
            ),
            const Spacer(),
            Text(data.value.toString(),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface,
              )),
          ]),
          const SizedBox(height: 10),
          Text(data.label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant, fontWeight: FontWeight.w600,
            )),
        ],
      ),
    );
  }

  Widget _buildFilterCard() {
    return _buildGlassCard(
      padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.tune_rounded,
                color: AppDesignSystem.primary,
                size: AppDesignSystem.iconSizeMD,
              ),
              const SizedBox(width: AppDesignSystem.spaceSM),
              Text(
                'Filters',
                style: AppDesignSystem.titleMedium.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              if (_hasActiveFilters)
                TextButton.icon(
                  onPressed: _clearFilters,
                  icon: const Icon(Icons.filter_alt_off_rounded),
                  label: const Text('Clear filters'),
                ),
            ],
          ),
          const SizedBox(height: AppDesignSystem.spaceMD),
          TextField(
            controller: _searchController,
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
            },
            decoration: InputDecoration(
              hintText: 'Search users by name, email, or phone',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon:
                  _searchQuery.isNotEmpty
                      ? IconButton(
                        onPressed: () {
                          setState(() {
                            _searchController.clear();
                            _searchQuery = '';
                          });
                        },
                        icon: const Icon(Icons.clear_rounded),
                      )
                      : null,
              filled: true,
              fillColor: AppDesignSystem.surfaceContainer,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
                borderSide: BorderSide(color: AppDesignSystem.outline),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
                borderSide: BorderSide(color: AppDesignSystem.primary),
              ),
            ),
          ),
          const SizedBox(height: AppDesignSystem.spaceMD),
          Text(
            'Role',
            style: AppDesignSystem.labelLarge.copyWith(
              fontWeight: FontWeight.w700,
              color: AppDesignSystem.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppDesignSystem.spaceSM),
          Wrap(
            spacing: AppDesignSystem.spaceSM,
            runSpacing: AppDesignSystem.spaceSM,
            children: [
              _buildRoleChip(
                label: 'All',
                icon: Icons.all_inclusive_rounded,
                selected: _roleFilter == UserRoleFilter.all,
                color: AppDesignSystem.primary,
                onSelected: () {
                  setState(() {
                    _roleFilter = UserRoleFilter.all;
                    _paymentFilter = BuyerPaymentFilter.all;
                  });
                },
              ),
              _buildRoleChip(
                label: 'Seller',
                icon: Icons.storefront_rounded,
                selected: _roleFilter == UserRoleFilter.seller,
                color: AppDesignSystem.secondary,
                onSelected: () {
                  setState(() {
                    _roleFilter = UserRoleFilter.seller;
                    _paymentFilter = BuyerPaymentFilter.all;
                  });
                },
              ),
              _buildRoleChip(
                label: 'Buyer',
                icon: Icons.shopping_bag_outlined,
                selected: _roleFilter == UserRoleFilter.buyer,
                color: AppDesignSystem.calm,
                onSelected: () {
                  setState(() {
                    _roleFilter = UserRoleFilter.buyer;
                  });
                },
              ),
            ],
          ),
          if (_roleFilter == UserRoleFilter.buyer) ...[
            const SizedBox(height: AppDesignSystem.spaceMD),
            Text(
              'Buyer payment status',
              style: AppDesignSystem.labelLarge.copyWith(
                fontWeight: FontWeight.w700,
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppDesignSystem.spaceSM),
            Wrap(
              spacing: AppDesignSystem.spaceSM,
              runSpacing: AppDesignSystem.spaceSM,
              children: [
                _buildPaymentChip(
                  label: 'All',
                  icon: Icons.layers_rounded,
                  selected: _paymentFilter == BuyerPaymentFilter.all,
                  color: AppDesignSystem.primary,
                  onSelected: () {
                    setState(() {
                      _paymentFilter = BuyerPaymentFilter.all;
                    });
                  },
                ),
                _buildPaymentChip(
                  label: 'Paid',
                  icon: Icons.verified_rounded,
                  selected: _paymentFilter == BuyerPaymentFilter.paid,
                  color: AppDesignSystem.success,
                  onSelected: () {
                    setState(() {
                      _paymentFilter = BuyerPaymentFilter.paid;
                    });
                  },
                ),
                _buildPaymentChip(
                  label: 'Not paid',
                  icon: Icons.hourglass_bottom_rounded,
                  selected: _paymentFilter == BuyerPaymentFilter.unpaid,
                  color: AppDesignSystem.warning,
                  onSelected: () {
                    setState(() {
                      _paymentFilter = BuyerPaymentFilter.unpaid;
                    });
                  },
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGlassCard({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(16),
    double radius = 18,
  }) {
    final theme = Theme.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.8),
        ),
      ),
      child: child,
    );
  }

  Widget _buildRoleChip({
    required String label,
    required IconData icon,
    required bool selected,
    required Color color,
    required VoidCallback onSelected,
  }) {
    return ChoiceChip(
      selected: selected,
      onSelected: (_) => onSelected(),
      showCheckmark: false,
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppDesignSystem.iconSizeSM, color: selected ? color : AppDesignSystem.onSurfaceVariant),
          const SizedBox(width: AppDesignSystem.spaceXS),
          Text(label),
        ],
      ),
      labelStyle: AppDesignSystem.bodyMedium.copyWith(
        color: selected ? color : AppDesignSystem.onSurfaceVariant,
        fontWeight: FontWeight.w600,
      ),
      selectedColor: color.withValues(alpha: 0.12),
      backgroundColor: AppDesignSystem.surface,
      side: BorderSide(
        color: selected ? color : AppDesignSystem.outline,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
      ),
    );
  }

  Widget _buildPaymentChip({
    required String label,
    required IconData icon,
    required bool selected,
    required Color color,
    required VoidCallback onSelected,
  }) {
    return ChoiceChip(
      selected: selected,
      onSelected: (_) => onSelected(),
      showCheckmark: false,
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppDesignSystem.iconSizeSM, color: selected ? color : AppDesignSystem.onSurfaceVariant),
          const SizedBox(width: AppDesignSystem.spaceXS),
          Text(label),
        ],
      ),
      labelStyle: AppDesignSystem.bodyMedium.copyWith(
        color: selected ? color : AppDesignSystem.onSurfaceVariant,
        fontWeight: FontWeight.w600,
      ),
      selectedColor: color.withValues(alpha: 0.12),
      backgroundColor: AppDesignSystem.surface,
      side: BorderSide(
        color: selected ? color : AppDesignSystem.outline,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
      ),
    );
  }

  Widget _buildResultsHeader() {
    final theme = Theme.of(context);
    return Row(
      children: [
        Text('Users', style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface,
        )),
        const SizedBox(width: 9),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text('${_filteredUsers.length} / ${_users.length}',
            style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700)),
        ),
        const Spacer(),
        if (_error != null)
          Text('Refresh issue', style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.error, fontWeight: FontWeight.w700,
          )),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Card(
      elevation: AppDesignSystem.cardElevation,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
        side: BorderSide(color: AppDesignSystem.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDesignSystem.spaceLG),
        child: Column(
          children: [
            Icon(
              Icons.manage_accounts_outlined,
              size: AppDesignSystem.iconSize2XL * 2,
              color: AppDesignSystem.onSurfaceSecondary,
            ),
            const SizedBox(height: AppDesignSystem.spaceMD),
            Text(
              'No users match the current filters',
              style: AppDesignSystem.titleLarge.copyWith(
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDesignSystem.spaceSM),
            Text(
              'Try a different search term, switch role filters, or clear the payment filter for buyers.',
              style: AppDesignSystem.bodyMedium.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            if (_hasActiveFilters) ...[
              const SizedBox(height: AppDesignSystem.spaceMD),
              FilledButton.icon(
                onPressed: _clearFilters,
                icon: const Icon(Icons.restart_alt_rounded),
                label: const Text('Reset filters'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDesignSystem.spaceLG),
        child: Card(
          elevation: AppDesignSystem.cardElevation,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
            side: BorderSide(color: AppDesignSystem.outline),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppDesignSystem.spaceLG),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline,
                  size: AppDesignSystem.iconSize2XL * 2,
                  color: AppDesignSystem.error,
                ),
                const SizedBox(height: AppDesignSystem.spaceMD),
                Text(
                  'Could not load users',
                  style: AppDesignSystem.titleLarge.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppDesignSystem.spaceSM),
                Text(
                  _error ?? 'Unknown error',
                  textAlign: TextAlign.center,
                  style: AppDesignSystem.bodyMedium.copyWith(
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppDesignSystem.spaceMD),
                FilledButton.icon(
                  onPressed: _loadUsers,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUserCard(User user) {
    final currentUser = ref.read(authServiceProvider).user;
    final isCurrentUser = currentUser?.id == user.id;
    final theme = Theme.of(context);
    final roleColor = switch (user.role) {
      'admin' => AppDesignSystem.error,
      'seller' => AppDesignSystem.secondary,
      'buyer' => AppDesignSystem.calm,
      _ => theme.colorScheme.onSurfaceVariant,
    };
    final paymentColor = user.isBuyer
        ? (user.registrationFeePaid ? AppDesignSystem.success : AppDesignSystem.warning)
        : theme.colorScheme.onSurfaceVariant;
    final paymentLabel = user.isBuyer
        ? (user.registrationFeePaid ? 'Registration paid' : 'Registration unpaid')
        : 'Payment not applicable';
    final sellerBadge = _sellerBadgeText(user);

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.8)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleAvatar(
            radius: 23,
            backgroundColor: AppDesignSystem.warmGold.withValues(alpha: 0.14),
            backgroundImage: (user.photoUrl != null && user.photoUrl!.isNotEmpty)
                ? NetworkImage(user.photoUrl!) : null,
            child: (user.photoUrl == null || user.photoUrl!.isEmpty)
                ? Text(_avatarLetter(user), style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.onSurface, fontWeight: FontWeight.w800,
                  )) : null,
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(user.name.isNotEmpty ? user.name : user.displayName,
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface,
              )),
            const SizedBox(height: 3),
            Text(user.email, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            if (user.phoneNumber?.isNotEmpty == true) ...[
              const SizedBox(height: 2),
              Text(user.phoneNumber!, style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant)),
            ],
          ])),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: roleColor.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(user.role.toUpperCase(), style: theme.textTheme.labelSmall?.copyWith(
              color: roleColor, fontWeight: FontWeight.w800, letterSpacing: 0.35,
            )),
          ),
        ]),
        const SizedBox(height: 13),
        Wrap(spacing: 7, runSpacing: 7, children: [
          _buildInfoChip(
            label: paymentLabel,
            icon: user.isBuyer
                ? (user.registrationFeePaid ? Icons.verified_rounded : Icons.hourglass_bottom_rounded)
                : Icons.info_outline_rounded,
            color: paymentColor,
          ),
          if (sellerBadge != null)
            _buildInfoChip(label: sellerBadge, icon: Icons.storefront_rounded, color: AppDesignSystem.calm),
          if (user.isAdmin)
            _buildInfoChip(label: 'System admin', icon: Icons.admin_panel_settings_rounded, color: AppDesignSystem.error),
          if (isCurrentUser)
            _buildInfoChip(label: 'Your account', icon: Icons.person_rounded, color: AppDesignSystem.primary),
        ]),
        const SizedBox(height: 13),
        Divider(height: 1, color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7)),
        const SizedBox(height: 9),
        Row(children: [
          const Spacer(),
          OutlinedButton.icon(
            onPressed: isCurrentUser ? null : () => _showRoleChangeDialog(user),
            icon: const Icon(Icons.manage_accounts_outlined, size: 17),
            label: const Text('Change role'),
            style: OutlinedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              textStyle: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: isCurrentUser ? null : () => _showDeleteConfirmation(user),
            icon: const Icon(Icons.delete_outline_rounded, size: 17),
            label: const Text('Delete'),
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
              side: BorderSide(color: theme.colorScheme.error.withValues(alpha: 0.5)),
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              textStyle: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ]),
      ]),
    );
  }

  Widget _buildUsersTable(BuildContext context) {
    return Card(
      elevation: AppDesignSystem.cardElevation,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
        side: BorderSide(color: AppDesignSystem.outline),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 1100),
            child: DataTable(
              headingRowColor: WidgetStatePropertyAll(
                AppDesignSystem.surfaceContainer,
              ),
              dataRowMinHeight: 76,
              dataRowMaxHeight: 96,
              columns: const [
                DataColumn(label: Text('User')),
                DataColumn(label: Text('Role')),
                DataColumn(label: Text('Payment')),
                DataColumn(label: Text('Seller info')),
                DataColumn(label: Text('Contact')),
                DataColumn(label: Text('Actions')),
              ],
              rows:
                  _filteredUsers.map((user) {
                    final currentUser = ref.read(authServiceProvider).user;
                    final isCurrentUser = currentUser?.id == user.id;

                    return DataRow(
                      cells: [
                        DataCell(_buildTableUserCell(user)),
                        DataCell(_buildTableRoleCell(user)),
                        DataCell(_buildTablePaymentCell(user)),
                        DataCell(_buildTableSellerCell(user)),
                        DataCell(_buildTableContactCell(user)),
                        DataCell(
                          Wrap(
                            spacing: AppDesignSystem.spaceSM,
                            children: [
                              TextButton.icon(
                                onPressed:
                                    isCurrentUser
                                        ? null
                                        : () => _showRoleChangeDialog(user),
                                icon: const Icon(
                                  Icons.edit_rounded,
                                  size: AppDesignSystem.iconSizeSM,
                                ),
                                label: const Text('Change'),
                              ),
                              TextButton.icon(
                                onPressed:
                                    isCurrentUser
                                        ? null
                                        : () => _showDeleteConfirmation(user),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: AppDesignSystem.iconSizeSM,
                                ),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppDesignSystem.error,
                                ),
                                label: const Text('Delete'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTableUserCell(User user) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: AppDesignSystem.avatarSizeSM / 2,
          backgroundColor: AppDesignSystem.primary.withValues(alpha: 0.12),
          backgroundImage:
              (user.photoUrl != null && user.photoUrl!.isNotEmpty)
                  ? NetworkImage(user.photoUrl!)
                  : null,
          child:
              (user.photoUrl == null || user.photoUrl!.isEmpty)
                  ? Text(
                    _avatarLetter(user),
                    style: AppDesignSystem.labelLarge.copyWith(
                      color: AppDesignSystem.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  )
                  : null,
        ),
        const SizedBox(width: AppDesignSystem.spaceSM),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      user.name.isNotEmpty ? user.name : user.displayName,
                      overflow: TextOverflow.ellipsis,
                      style: AppDesignSystem.bodyLarge.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (ref.read(authServiceProvider).user?.id == user.id)
                    Padding(
                      padding: const EdgeInsets.only(left: AppDesignSystem.spaceXS),
                      child: Text(
                        'You',
                        style: AppDesignSystem.labelSmall.copyWith(
                          color: AppDesignSystem.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppDesignSystem.spaceXS),
              Text(
                user.email,
                overflow: TextOverflow.ellipsis,
                style: AppDesignSystem.bodySmall.copyWith(
                  color: AppDesignSystem.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTableRoleCell(User user) {
    final roleColor = switch (user.role) {
      'admin' => AppDesignSystem.error,
      'seller' => AppDesignSystem.secondary,
      'buyer' => AppDesignSystem.calm,
      _ => AppDesignSystem.onSurfaceVariant,
    };

    return _buildInfoChip(
      label: user.role.toUpperCase(),
      icon: switch (user.role) {
        'admin' => Icons.admin_panel_settings_rounded,
        'seller' => Icons.storefront_rounded,
        _ => Icons.shopping_bag_outlined,
      },
      color: roleColor,
    );
  }

  Widget _buildTablePaymentCell(User user) {
    if (!user.isBuyer) {
      return _buildInfoChip(
        label: 'Not required',
        icon: Icons.block_rounded,
        color: AppDesignSystem.onSurfaceSecondary,
      );
    }

    return _buildInfoChip(
      label: user.registrationFeePaid ? 'Paid' : 'Not paid',
      icon:
          user.registrationFeePaid
              ? Icons.verified_rounded
              : Icons.hourglass_bottom_rounded,
      color:
          user.registrationFeePaid
              ? AppDesignSystem.success
              : AppDesignSystem.warning,
    );
  }

  Widget _buildTableSellerCell(User user) {
    final sellerBadge = _sellerBadgeText(user);
    if (sellerBadge == null) {
      return Text(
        '—',
        style: AppDesignSystem.bodyMedium.copyWith(
          color: AppDesignSystem.onSurfaceSecondary,
        ),
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 220),
      child: Text(
        sellerBadge,
        overflow: TextOverflow.ellipsis,
        style: AppDesignSystem.bodyMedium.copyWith(
          color: AppDesignSystem.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _buildTableContactCell(User user) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          user.phoneNumber?.isNotEmpty == true ? user.phoneNumber! : 'No phone',
          style: AppDesignSystem.bodyMedium.copyWith(
            color: AppDesignSystem.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppDesignSystem.spaceXS),
        Text(
          user.displayName,
          style: AppDesignSystem.bodySmall.copyWith(
            color: AppDesignSystem.onSurfaceSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoChip({
    required String label,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDesignSystem.spaceMD,
        vertical: AppDesignSystem.spaceXS,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppDesignSystem.iconSizeXS + 2, color: color),
          const SizedBox(width: AppDesignSystem.spaceXS),
          Text(
            label,
            style: AppDesignSystem.labelMedium.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  String _avatarLetter(User user) {
    final source = user.name.isNotEmpty ? user.name : user.displayName;
    if (source.isEmpty) return '?';
    return source[0].toUpperCase();
  }

  String? _sellerBadgeText(User user) {
    if (!user.isSeller) return null;
    final sellerProfile = user.sellerProfile;
    final businessName = sellerProfile?['businessName']?.toString();
    final businessCategory = sellerProfile?['businessCategory']?.toString();

    if ((businessName ?? '').isNotEmpty) return businessName;
    if ((businessCategory ?? '').isNotEmpty) return businessCategory;
    return 'Seller profile';
  }

  void _showRoleChangeDialog(User user) {
    final roles = ['buyer', 'seller', 'admin'];
    String selectedRole = user.role;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text('Change role for ${user.name}'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    selectedRole == 'seller' && !user.isSeller
                        ? 'Promoting this account activates its seller profile and storefront.'
                        : user.isSeller && selectedRole != 'seller'
                            ? 'Changing this seller to another role disables the public storefront while preserving its seller records.'
                            : 'This change updates the account permissions used across MUDAY.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppDesignSystem.spaceMD),
                  ...roles.map(
                    (role) => Padding(
                      padding: const EdgeInsets.only(bottom: AppDesignSystem.spaceSM),
                      child: ChoiceChip(
                        selected: selectedRole == role,
                        onSelected: (_) {
                          setState(() {
                            selectedRole = role;
                          });
                        },
                        showCheckmark: false,
                        label: Text(role.toUpperCase()),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    Navigator.of(context).pop();
                    await _updateUserRole(
                      user.id,
                      selectedRole,
                    );
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showDeleteConfirmation(User user) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete user'),
          content: Text('Are you sure you want to delete ${user.name}?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _deleteUser(user.id);
              },
              style: TextButton.styleFrom(foregroundColor: AppDesignSystem.error),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _updateUserRole(
    String userId,
    String role, {
    bool markVerified = true,
  }) async {
    logger.i('Updating user role - userId: $userId, role: $role');

    setState(() {
      _isLoading = true;
    });

    try {
      final authService = ref.read(authServiceProvider.notifier);
      await authService.updateUserRole(
        userId,
        role,
        markVerified: markVerified,
      );

      await _loadUsers();
      await _refreshSellerCaches();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Role updated successfully')),
      );
    } catch (e) {
      logger.e('Error updating role: $e');
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating role: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _deleteUser(String userId) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final authService = ref.read(authServiceProvider.notifier);
      await authService.deleteUser(userId);

      await _loadUsers();
      await _refreshSellerCaches();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User deleted successfully')),
      );
    } catch (e) {
      logger.e('Error deleting user: $e');
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error deleting user: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _refreshSellerCaches() async {
    await DataPreloader.clearTopSellersCache();
    await DataPreloader.clearAllSellersCache();
    ref.invalidate(topSellersProvider);
    ref.invalidate(allSellersProvider);
  }
}

class _UserStatCardData {
  const _UserStatCardData({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color color;
}
