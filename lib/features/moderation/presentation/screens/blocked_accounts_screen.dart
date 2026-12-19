import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/moderation/services/moderation_service.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

class BlockedAccountsScreen extends ConsumerStatefulWidget {
  const BlockedAccountsScreen({super.key});

  @override
  ConsumerState<BlockedAccountsScreen> createState() => _BlockedAccountsScreenState();
}

class _BlockedAccountsScreenState extends ConsumerState<BlockedAccountsScreen> {
  List<Map<String, dynamic>> _blockedUsers = const [];
  final Set<String> _processingIds = {};
  bool _isLoading = true;
  String? _error;
  String? _loadedUserId;

  ModerationService get _service => ref.read(moderationServiceProvider);

  @override
  void initState() {
    super.initState();
    _loadedUserId = ref.read(authServiceProvider).user?.id;
    _loadBlockedUsers();
  }

  Future<void> _loadBlockedUsers() async {
    final userId = ref.read(authServiceProvider).user?.id;
    if (userId == null) {
      if (!mounted) return;
      setState(() {
        _blockedUsers = const [];
        _isLoading = false;
        _error = null;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final rows = await _service.getBlockedUsers();
      if (!mounted || ref.read(authServiceProvider).user?.id != userId) return;
      setState(() {
        _blockedUsers = rows;
        _isLoading = false;
        _loadedUserId = userId;
      });
    } catch (_) {
      if (!mounted || ref.read(authServiceProvider).user?.id != userId) return;
      setState(() {
        _error = 'Blocked accounts could not be loaded. Please try again.';
        _isLoading = false;
      });
    }
  }

  Future<void> _unblock(String userId, String displayName) async {
    final accountId = ref.read(authServiceProvider).user?.id;
    if (accountId == null || accountId != _loadedUserId ||
        _processingIds.contains(userId)) return;
    setState(() => _processingIds.add(userId));
    try {
      await _service.unblockUser(userId);
      if (!mounted || ref.read(authServiceProvider).user?.id != accountId) return;
      setState(() {
        _blockedUsers = _blockedUsers
            .where((user) => user['blocked_id']?.toString() != userId)
            .toList();
        _processingIds.remove(userId);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$displayName has been unblocked.')),
      );
    } catch (_) {
      if (!mounted || ref.read(authServiceProvider).user?.id != accountId) return;
      setState(() => _processingIds.remove(userId));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not unblock this account. Please try again.')),
      );
    }
  }

  String _name(Map<String, dynamic> user) {
    for (final key in ['display_name', 'shop_name', 'name']) {
      final value = user[key]?.toString().trim() ?? '';
      if (value.isNotEmpty) return value;
    }
    final id = user['blocked_id']?.toString() ?? '';
    return id.length >= 8 ? 'Blocked account · ${id.substring(0, 8)}' : 'Blocked account';
  }

  String _blockedDate(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return 'Blocked account';
    return 'Blocked on ${DateFormat('MMM d, yyyy').format(date.toLocal())}';
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authServiceProvider);
    ref.listen(authServiceProvider, (previous, next) {
      final nextId = next.user?.id;
      if (nextId == _loadedUserId) return;
      _loadedUserId = nextId;
      _blockedUsers = const [];
      _processingIds.clear();
      if (mounted) _loadBlockedUsers();
    });

    final isDesktop = WebLayout.isDesktopWeb(context);
    final theme = Theme.of(context);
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
          'Blocked accounts',
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _isLoading ? null : _loadBlockedUsers,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: !authState.isAuthenticated
          ? const Center(child: Text('Sign in to manage blocked accounts.'))
          : RefreshIndicator(
              onRefresh: _loadBlockedUsers,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.symmetric(
                  horizontal: AppDesignSystem.getResponsivePadding(context).left,
                  vertical: 20,
                ),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 820),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: theme.colorScheme.outlineVariant),
                            ),
                            child: Text(
                              'Accounts you block cannot message you. Their seller profiles and listings are hidden while the block is active. You can restore access at any time.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                height: 1.45,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (_isLoading)
                            const Padding(
                              padding: EdgeInsets.all(48),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else if (_error != null)
                            _BlockedEmptyState(
                              icon: Icons.error_outline_rounded,
                              message: _error!,
                              actionLabel: 'Try again',
                              onPressed: _loadBlockedUsers,
                            )
                          else if (_blockedUsers.isEmpty)
                            const _BlockedEmptyState(
                              icon: Icons.shield_outlined,
                              message: 'You have not blocked any accounts.',
                            )
                          else
                            ..._blockedUsers.map((user) {
                              final id = user['blocked_id']?.toString() ?? '';
                              final name = _name(user);
                              final photo = user['photo_url']?.toString();
                              final processing = _processingIds.contains(id);
                              return Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(13),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: theme.colorScheme.outlineVariant),
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 23,
                                      backgroundColor: theme.colorScheme.primaryContainer,
                                      foregroundImage: photo != null && photo.startsWith('http')
                                          ? NetworkImage(photo)
                                          : null,
                                      child: Text(
                                        name.isNotEmpty ? name.characters.first.toUpperCase() : '?',
                                        style: TextStyle(
                                          color: theme.colorScheme.onPrimaryContainer,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.titleSmall?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            _blockedDate(user['created_at']),
                                            style: theme.textTheme.bodySmall?.copyWith(
                                              color: theme.colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    TextButton(
                                      onPressed: processing || id.isEmpty
                                          ? null
                                          : () => _unblock(id, name),
                                      child: processing
                                          ? const SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(strokeWidth: 2),
                                            )
                                          : const Text('Unblock'),
                                    ),
                                  ],
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                  ),
                  if (isDesktop) ...[
                    const SizedBox(height: 28),
                    const WebFooter(),
                  ],
                ],
              ),
            ),
    );
  }
}

class _BlockedEmptyState extends StatelessWidget {
  const _BlockedEmptyState({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onPressed,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
      child: Column(
        children: [
          Icon(icon, size: 38, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
          if (actionLabel != null && onPressed != null) ...[
            const SizedBox(height: 12),
            FilledButton.tonal(onPressed: onPressed, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}
