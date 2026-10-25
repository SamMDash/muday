import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/notifications/data/models/notification_item_model.dart';
import 'package:zemen/features/notifications/presentation/providers/notification_provider.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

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
      body: Stack(
        children: [
          // Background Pattern Layer
          Positioned.fill(
            child: Image.asset(
              'assets/images/ethiopian_pattern_bg.jpg',
              fit: BoxFit.cover,
            ),
          ),

          // Warm Cream Veil
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppDesignSystem.warmCream.withValues(alpha: 0.85),
                    AppDesignSystem.warmCream.withValues(alpha: 0.95),
                  ],
                ),
              ),
            ),
          ),

          Column(
            children: [
              _buildAppBar(state),
              _buildFilterSection(state),
              Expanded(
                child: state.isLoading
                    ? const Center(child: CircularProgressIndicator(color: AppDesignSystem.warmGold))
                    : state.notifications.isEmpty
                    ? const _EmptyNotificationsView()
                    : WebLayout.isDesktopWeb(context)
                        ? SingleChildScrollView(
                            controller: _scrollController,
                            child: Column(
                              children: [
                                WebLayout.constrain(
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                                    child: Center(
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(maxWidth: 880),
                                        child: Column(
                                          children: [
                                            ...state.notifications.map((item) => _buildNotificationItem(item)),
                                            if (state.isLoadingMore)
                                              const Padding(
                                                padding: EdgeInsets.symmetric(vertical: 24),
                                                child: Center(child: CircularProgressIndicator(color: AppDesignSystem.warmGold)),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const WebFooter(),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            color: AppDesignSystem.warmGold,
                            onRefresh: () => ref.read(notificationProvider.notifier).refreshNotifications(),
                            child: ListView.builder(
                              controller: _scrollController,
                              padding: const EdgeInsets.all(16),
                              itemCount: state.notifications.length + (state.isLoadingMore ? 1 : 0),
                              itemBuilder: (context, index) {
                                if (index == state.notifications.length) {
                                  return const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 24),
                                    child: Center(child: CircularProgressIndicator(color: AppDesignSystem.warmGold)),
                                  );
                                }

                                final item = state.notifications[index];
                                return _buildNotificationItem(item);
                              },
                            ),
                          ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar(dynamic state) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.4),
            border: Border(
              bottom: BorderSide(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: Text(
              'Notifications',
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.warmBrown,
                fontWeight: FontWeight.w900,
              ),
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppDesignSystem.warmBrown, size: 20),
              onPressed: () => Navigator.of(context).pop(),
            ),
            actions: [
              if (state.unreadCount > 0)
                IconButton(
                  icon: const Icon(Icons.done_all_rounded, color: AppDesignSystem.warmBrown),
                  tooltip: 'Mark all as read',
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await ref.read(notificationProvider.notifier).markAllAsRead();
                    messenger.showSnackBar(
                      const SnackBar(content: Text('All notifications marked as read')),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterSection(dynamic state) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            border: Border(
              bottom: BorderSide(color: AppDesignSystem.warmGold.withValues(alpha: 0.1)),
            ),
          ),
          child: Row(
            children: [
              _FilterChip(
                label: 'All Activity',
                selected: !state.unreadOnly,
                onTap: () => ref.read(notificationProvider.notifier).toggleUnreadOnly(false),
              ),
              const SizedBox(width: 10),
              _FilterChip(
                label: 'New Updates (${state.unreadCount})',
                selected: state.unreadOnly,
                onTap: () => ref.read(notificationProvider.notifier).toggleUnreadOnly(true),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationItem(NotificationItemModel item) {
    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: AppDesignSystem.error.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: const Icon(Icons.delete_sweep_rounded, color: Colors.white, size: 28),
      ),
      onDismissed: (_) async {
        await ref.read(notificationProvider.notifier).deleteNotification(item.id);
      },
      child: _NotificationTile(
        item: item,
        onTap: () => _onNotificationTap(item),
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
      context.pushNamed(
        'sellerProfile',
        pathParameters: {'id': sellerId.trim()},
      );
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
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: selected ? AppDesignSystem.warmGold : AppDesignSystem.warmGold.withValues(alpha: 0.1),
          border: Border.all(
            color: selected ? AppDesignSystem.warmGold : AppDesignSystem.warmGold.withValues(alpha: 0.2),
          ),
          boxShadow: selected ? [
            BoxShadow(color: AppDesignSystem.warmGold.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4))
          ] : null,
        ),
        child: Text(
          label,
          style: AppDesignSystem.labelMedium.copyWith(
            color: selected ? Colors.black87 : AppDesignSystem.warmBrown,
            fontWeight: FontWeight.w900,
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
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
                border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.2), width: 2),
              ),
              child: const Icon(
                Icons.notifications_paused_rounded,
                color: AppDesignSystem.warmGold,
                size: 48,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              "Silence for now",
              style: AppDesignSystem.titleMedium.copyWith(fontWeight: FontWeight.w900, color: AppDesignSystem.warmBrown),
            ),
            const SizedBox(height: 12),
            Text(
              'Your cultural updates and order milestones will appear here once they arrive.',
              textAlign: TextAlign.center,
              style: AppDesignSystem.bodyMedium.copyWith(
                color: AppDesignSystem.warmBrown.withValues(alpha: 0.7),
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

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              color: item.isRead ? Colors.white.withValues(alpha: 0.35) : Colors.white.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: item.isRead 
                  ? AppDesignSystem.warmGold.withValues(alpha: 0.1) 
                  : AppDesignSystem.warmGold.withValues(alpha: 0.4),
                width: item.isRead ? 1 : 1.5,
              ),
              boxShadow: !item.isRead ? [
                BoxShadow(color: AppDesignSystem.warmGold.withValues(alpha: 0.1), blurRadius: 10)
              ] : null,
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      margin: const EdgeInsets.only(top: 4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: item.isRead ? Colors.transparent : AppDesignSystem.warmGold,
                        border: Border.all(
                          color: AppDesignSystem.warmGold.withValues(alpha: 0.3),
                          width: 2,
                        ),
                        boxShadow: !item.isRead ? [
                          BoxShadow(color: AppDesignSystem.warmGold.withValues(alpha: 0.5), blurRadius: 4)
                        ] : null,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  item.title,
                                  style: AppDesignSystem.bodyMedium.copyWith(
                                    fontWeight: item.isRead ? FontWeight.w700 : FontWeight.w900,
                                    color: AppDesignSystem.warmBrown,
                                  ),
                                ),
                              ),
                              _TypeBadge(type: item.type),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item.body,
                            style: AppDesignSystem.bodySmall.copyWith(
                              color: AppDesignSystem.warmBrown.withValues(alpha: 0.7),
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            relativeTime,
                            style: AppDesignSystem.labelSmall.copyWith(
                              color: AppDesignSystem.warmBrown.withValues(alpha: 0.5),
                              fontWeight: FontWeight.w600,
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
        bg = AppDesignSystem.warmGold.withValues(alpha: 0.1);
        fg = AppDesignSystem.warmBrown;
        break;
      case 'payment':
        bg = Colors.green.withValues(alpha: 0.1);
        fg = Colors.green;
        break;
      case 'promotion':
        bg = Colors.orange.withValues(alpha: 0.1);
        fg = Colors.orange;
        break;
      case 'security':
        bg = Colors.red.withValues(alpha: 0.1);
        fg = Colors.red;
        break;
      default:
        bg = AppDesignSystem.warmBrown.withValues(alpha: 0.05);
        fg = AppDesignSystem.warmBrown.withValues(alpha: 0.6);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: fg.withValues(alpha: 0.2)),
      ),
      child: Text(
        type.toUpperCase(),
        style: TextStyle(
          color: fg, 
          fontSize: 10, 
          fontWeight: FontWeight.w900,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
