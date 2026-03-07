import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/chat/data/models/chat_message.dart';
import 'package:zemen/features/chat/services/chat_service.dart';
import 'package:zemen/shared/widgets/login_promotional_sheet.dart';

class ChatInboxScreen extends ConsumerStatefulWidget {
  const ChatInboxScreen({super.key});

  @override
  ConsumerState<ChatInboxScreen> createState() => _ChatInboxScreenState();
}

class _ChatInboxScreenState extends ConsumerState<ChatInboxScreen> {
  final List<ChatConversationSummary> _conversations = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;
  int _page = 1;
  bool _hasMore = true;

  ChatService get _chatService => ref.read(chatServiceProvider);

  @override
  void initState() {
    super.initState();
    _loadConversations(initial: true);
  }

  Future<void> _loadConversations({bool initial = false}) async {
    if (initial) {
      setState(() {
        _isLoading = true;
        _error = null;
        _page = 1;
        _hasMore = true;
      });
    }

    try {
      final conversations = await _chatService.getConversations(
        page: _page,
        limit: 20,
      );

      if (!mounted) return;
      setState(() {
        if (initial) {
          _conversations
            ..clear()
            ..addAll(conversations);
        } else {
          _conversations.addAll(conversations);
        }
        _isLoading = false;
        _isLoadingMore = false;
        _error = null;
        _hasMore = conversations.length >= 20;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isLoadingMore = false;
        _error = 'Failed to load your conversations';
      });
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || !_hasMore) return;
    setState(() => _isLoadingMore = true);
    _page += 1;
    await _loadConversations();
  }

  String _formatTimestamp(DateTime? dateTime) {
    if (dateTime == null) return '';
    final now = DateTime.now();
    final date = DateTime(dateTime.year, dateTime.month, dateTime.day);
    final today = DateTime(now.year, now.month, now.day);
    if (date == today) return DateFormat('h:mm a').format(dateTime);
    if (date == today.subtract(const Duration(days: 1))) return 'Yesterday';
    return DateFormat('MMM d').format(dateTime);
  }

  void _openConversation(ChatConversationSummary item) {
    context.push(
      '/product/${item.productId}/chat',
      extra: {
        'sellerId': item.sellerId,
        'buyerId': item.buyerId,
        'productName': item.productName,
        'sellerName': item.sellerName ?? '',
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authServiceProvider);
    if (!authState.isAuthenticated) {
      return Scaffold(
        appBar: AppBar(title: const Text('Messages')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.chat_bubble_outline,
                  size: 56,
                  color: AppDesignSystem.onSurfaceVariant,
                ),
                const SizedBox(height: 12),
                Text(
                  'Sign in to view your chats',
                  style: AppDesignSystem.titleMedium,
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () => LoginPromotionalSheet.show(context),
                  child: const Text('Sign In'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, style: AppDesignSystem.bodyMedium),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: () => _loadConversations(initial: true),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : _conversations.isEmpty
                  ? Center(
                      child: Text(
                        'No conversations yet',
                        style: AppDesignSystem.bodyMedium,
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () => _loadConversations(initial: true),
                      child: NotificationListener<ScrollNotification>(
                        onNotification: (notification) {
                          if (notification.metrics.pixels >=
                              notification.metrics.maxScrollExtent - 180) {
                            _loadMore();
                          }
                          return false;
                        },
                        child: ListView.separated(
                          itemCount: _conversations.length + (_isLoadingMore ? 1 : 0),
                          separatorBuilder: (_, __) =>
                              const Divider(height: 1, color: AppDesignSystem.outlineVariant),
                          itemBuilder: (context, index) {
                            if (_isLoadingMore && index == _conversations.length) {
                              return const Padding(
                                padding: EdgeInsets.all(16),
                                child: Center(
                                  child: SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                ),
                              );
                            }

                            final item = _conversations[index];
                            final lastMessage = item.lastMessageText?.trim().isNotEmpty == true
                                ? item.lastMessageText!.trim()
                                : 'No messages yet';
                            final name = item.isCurrentUserSeller
                                ? (item.buyerName ?? 'Buyer')
                                : (item.sellerName ?? 'Seller');

                            return ListTile(
                              onTap: () => _openConversation(item),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              leading: CircleAvatar(
                                backgroundColor: AppDesignSystem.surfaceVariant,
                                child: Text(
                                  name.isNotEmpty ? name[0].toUpperCase() : 'U',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppDesignSystem.primary,
                                  ),
                                ),
                              ),
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppDesignSystem.bodyLarge.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _formatTimestamp(item.lastMessageCreatedAt),
                                    style: AppDesignSystem.bodySmall.copyWith(
                                      color: AppDesignSystem.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text(
                                    item.productName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppDesignSystem.bodySmall.copyWith(
                                      color: AppDesignSystem.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          lastMessage,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppDesignSystem.bodyMedium,
                                        ),
                                      ),
                                      if (item.unreadCount > 0)
                                        Container(
                                          margin: const EdgeInsets.only(left: 8),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppDesignSystem.primary,
                                            borderRadius: BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            item.unreadCount > 99
                                                ? '99+'
                                                : '${item.unreadCount}',
                                            style: AppDesignSystem.bodySmall.copyWith(
                                              color: AppDesignSystem.onPrimary,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
    );
  }
}
