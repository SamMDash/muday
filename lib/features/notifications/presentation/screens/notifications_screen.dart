import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/notifications/data/models/notification_item_model.dart';
import 'package:zemen/features/notifications/presentation/providers/notification_provider.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(notificationProvider.notifier).refreshNotifications();
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 280) {
      ref.read(notificationProvider.notifier).fetchNextPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationProvider);

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: AppBar(
        backgroundColor: AppDesignSystem.surface,
        elevation: 0,
        title: const Text(
          'Notifications',
          style: TextStyle(
            color: AppDesignSystem.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppDesignSystem.onSurface),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all, color: AppDesignSystem.onSurface),
            tooltip: 'Mark all as read',
            onPressed:
                state.unreadCount == 0
                    ? null
                    : () async {
                      final messenger = ScaffoldMessenger.of(context);
                      await ref
                          .read(notificationProvider.notifier)
                          .markAllAsRead();
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('All notifications marked as read'),
                        ),
                      );
                    },
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: AppDesignSystem.surface,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              children: [
                _FilterChip(
                  label: 'All',
                  selected: !state.unreadOnly,
                  onTap:
                      () => ref
                          .read(notificationProvider.notifier)
                          .toggleUnreadOnly(false),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Unread (${state.unreadCount})',
                  selected: state.unreadOnly,
                  onTap:
                      () => ref
                          .read(notificationProvider.notifier)
                          .toggleUnreadOnly(true),
                ),
              ],
            ),
          ),
          Expanded(
            child:
                state.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : state.notifications.isEmpty
                    ? const _EmptyNotificationsView()
                    : RefreshIndicator(
                      onRefresh:
                          () =>
                              ref
                                  .read(notificationProvider.notifier)
                                  .refreshNotifications(),
                      child: ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount:
                            state.notifications.length +
                            (state.isLoadingMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == state.notifications.length) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Center(child: CircularProgressIndicator()),
                            );
                          }

                          final item = state.notifications[index];
                          return Dismissible(
                            key: ValueKey(item.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: AppDesignSystem.error,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              child: const Icon(
                                Icons.delete_outline,
                                color: Colors.white,
                              ),
                            ),
                            onDismissed: (_) async {
                              await ref
                                  .read(notificationProvider.notifier)
                                  .deleteNotification(item.id);
                            },
                            child: _NotificationTile(
                              item: item,
                              onTap: () => _onNotificationTap(item),
                            ),
                          );
                        },
                      ),
                    ),
          ),
        ],
      ),
    );
  }

  Future<void> _onNotificationTap(NotificationItemModel item) async {
    if (!item.isRead) {
      await ref.read(notificationProvider.notifier).markAsRead(item.id);
    }

    if (!mounted) return;

    final explicitPath = item.data['path']?.toString();
    if (explicitPath != null && explicitPath.isNotEmpty) {
      context.push(explicitPath);
      return;
    }

    final orderId = item.data['orderId']?.toString();
    if (orderId != null && orderId.isNotEmpty) {
      context.push('/orders/$orderId');
      return;
    }

    final productId = item.data['productId']?.toString();
    if (productId != null && productId.isNotEmpty) {
      context.push('/product/$productId');
      return;
    }

    final chatProductId = item.data['chatProductId']?.toString();
    if (chatProductId != null && chatProductId.isNotEmpty) {
      final extra = <String, String>{
        if ((item.data['sellerId']?.toString() ?? '').isNotEmpty)
          'sellerId': item.data['sellerId'].toString(),
        if ((item.data['buyerId']?.toString() ?? '').isNotEmpty)
          'buyerId': item.data['buyerId'].toString(),
        if ((item.data['sellerName']?.toString() ?? '').isNotEmpty)
          'sellerName': item.data['sellerName'].toString(),
        if ((item.data['productName']?.toString() ?? '').isNotEmpty)
          'productName': item.data['productName'].toString(),
      };

      context.push('/product/$chatProductId/chat', extra: extra);
      return;
    }

    final sellerId = item.data['sellerId']?.toString();
    if (sellerId != null && sellerId.isNotEmpty) {
      context.push('/seller/$sellerId');
      return;
    }
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color:
              selected
                  ? AppDesignSystem.primary
                  : AppDesignSystem.surfaceContainer,
        ),
        child: Text(
          label,
          style: TextStyle(
            color:
                selected
                    ? AppDesignSystem.onPrimary
                    : AppDesignSystem.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _EmptyNotificationsView extends StatelessWidget {
  const _EmptyNotificationsView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppDesignSystem.surfaceContainer,
              ),
              child: const Icon(
                Icons.notifications_none,
                color: AppDesignSystem.onSurfaceVariant,
                size: 42,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              "You don't have any notifications yet",
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              'As soon as your orders and account activity updates, they will appear here.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.onTap});

  final NotificationItemModel item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final relativeTime = DateFormat('MMM d, h:mm a').format(item.createdAt);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color:
          item.isRead
              ? AppDesignSystem.surface
              : AppDesignSystem.infoContainer.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppDesignSystem.outline),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.only(top: 6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color:
                      item.isRead
                          ? AppDesignSystem.outline
                          : AppDesignSystem.info,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight:
                            item.isRead ? FontWeight.w600 : FontWeight.w700,
                        color: AppDesignSystem.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.body,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppDesignSystem.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _TypeBadge(type: item.type),
                        const Spacer(),
                        Text(
                          relativeTime,
                          style: Theme.of(
                            context,
                          ).textTheme.bodySmall?.copyWith(
                            color: AppDesignSystem.onSurfaceSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  const _TypeBadge({required this.type});

  final String type;

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    switch (type) {
      case 'order':
        bg = AppDesignSystem.infoContainer;
        fg = AppDesignSystem.info;
        break;
      case 'payment':
        bg = AppDesignSystem.successContainer;
        fg = AppDesignSystem.success;
        break;
      case 'promotion':
        bg = AppDesignSystem.warningContainer;
        fg = AppDesignSystem.warning;
        break;
      case 'security':
        bg = AppDesignSystem.errorContainer;
        fg = AppDesignSystem.error;
        break;
      default:
        bg = AppDesignSystem.surfaceContainer;
        fg = AppDesignSystem.onSurfaceVariant;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        type.toUpperCase(),
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}
