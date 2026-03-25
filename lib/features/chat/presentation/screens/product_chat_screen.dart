import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/chat/data/models/chat_message.dart';
import 'package:zemen/features/chat/services/chat_service.dart';
import 'package:zemen/features/chat/presentation/widgets/product_message_card.dart';
import 'package:zemen/shared/widgets/login_promotional_sheet.dart';

class ProductChatScreen extends ConsumerStatefulWidget {
  final String productId;
  final String sellerId;
  final String? buyerId;
  final String productName;
  final String? sellerName;
  final ProductSnapshot? initialProduct;

  const ProductChatScreen({
    super.key,
    required this.productId,
    required this.sellerId,
    this.buyerId,
    required this.productName,
    this.sellerName,
    this.initialProduct,
  });

  @override
  ConsumerState<ProductChatScreen> createState() => _ProductChatScreenState();
}

class _ProductChatScreenState extends ConsumerState<ProductChatScreen> {
  final _controller = TextEditingController();
  final _listController = ScrollController();
  final _focusNode = FocusNode();
  Timer? _pollTimer;
  List<ChatMessage> _messages = const [];
  ChatConversationSummary? _conversation;
  bool _isLoading = true;
  bool _isRefreshing = false;
  bool _isSending = false;
  String? _error;
  String? _resolvedSellerId;
  String? _resolvedBuyerId;

  ChatService get _chatService => ref.read(chatServiceProvider);

  @override
  void initState() {
    super.initState();
    _bootstrapConversation();
    _pollTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      _loadMessages(silent: true);
    });
    if (widget.initialProduct != null) {
      _focusNode.requestFocus();
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _controller.dispose();
    _listController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _bootstrapConversation() async {
    try {
      final summary = await _chatService.getConversationSummary(
        productId: widget.productId,
        sellerId: widget.sellerId,
        buyerId: widget.buyerId,
      );

      if (!mounted) return;

      setState(() {
        _conversation = summary;
        _resolvedSellerId = summary.sellerId;
        _resolvedBuyerId = summary.buyerId;
      });
    } catch (_) {
      // Keep chat usable even if summary endpoint fails.
      if (widget.sellerId.trim().isNotEmpty) {
        _resolvedSellerId = widget.sellerId.trim();
      }
      if (widget.buyerId != null && widget.buyerId!.trim().isNotEmpty) {
        _resolvedBuyerId = widget.buyerId!.trim();
      }
    }

    await _loadMessages(initial: true);

    // Auto-send product context if provided and not already resent
    if (widget.initialProduct != null && mounted) {
      final lastMessage = _messages.isNotEmpty ? _messages.last : null;
      final isDuplicate = lastMessage != null &&
          lastMessage.type == 'product_reference' &&
          lastMessage.productId == widget.initialProduct!.id;

      if (!isDuplicate) {
        _sendProductContext();
      }
    }
  }

  Future<void> _sendProductContext() async {
    try {
      final sent = await _chatService.sendMessage(
        productId: widget.productId,
        sellerId: _resolvedSellerId,
        buyerId: _resolvedBuyerId,
        type: 'product_reference',
        productSnapshot: widget.initialProduct,
      );
      if (!mounted) return;
      setState(() {
        _messages = _mergeMessages(_messages, [sent]);
      });
    } catch (_) {
      // Fail silently for auto-sent messages to not interrupt user
    }
  }

  List<ChatMessage> _mergeMessages(
    List<ChatMessage> current,
    List<ChatMessage> incoming,
  ) {
    final byId = <String, ChatMessage>{};
    for (final message in current) {
      byId[message.id] = message;
    }
    for (final message in incoming) {
      byId[message.id] = message;
    }
    final merged =
        byId.values.toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return merged;
  }

  Future<void> _loadMessages({
    bool initial = false,
    bool silent = false,
  }) async {
    final wasNearBottom = _isNearBottom();

    if (!silent && mounted) {
      setState(() {
        _isRefreshing = !initial;
      });
    }

    try {
      final messages = await _chatService.getMessages(
        productId: widget.productId,
        sellerId: _resolvedSellerId,
        buyerId: _resolvedBuyerId,
      );

      if (!mounted) return;

      final merged = _mergeMessages(_messages, messages);

      setState(() {
        _messages = merged;
        _isLoading = false;
        _isRefreshing = false;
        _error = null;
      });

      final currentUserId = ref.read(authServiceProvider).user?.id;
      final hasUnreadFromOther =
          merged.any((msg) => !msg.isRead && msg.senderId != currentUserId);

      if (hasUnreadFromOther) {
        await _chatService.markMessagesRead(
          productId: widget.productId,
          sellerId: _resolvedSellerId,
          buyerId: _resolvedBuyerId,
        );
      }

      if (mounted && (initial || wasNearBottom)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_listController.hasClients) {
            _listController.jumpTo(_listController.position.maxScrollExtent);
          }
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isRefreshing = false;
        if (initial || _messages.isEmpty) {
          _error = 'Failed to load chat messages';
        }
      });
    }
  }

  Future<void> _sendMessage() async {
    final authState = ref.read(authServiceProvider);
    final user = authState.user;
    if (user == null) {
      LoginPromotionalSheet.show(context);
      return;
    }
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    if (_isSending) return;

    setState(() {
      _isSending = true;
    });

    _controller.clear();

    try {
      final sent = await _chatService.sendMessage(
        productId: widget.productId,
        sellerId: _resolvedSellerId,
        buyerId: _resolvedBuyerId,
        text: text,
      );
      if (!mounted) return;
      setState(() {
        _messages = _mergeMessages(_messages, [sent]);
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_listController.hasClients) {
          _listController.animateTo(
            _listController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      });
    } catch (_) {
      if (!mounted) return;
      _controller.text = text;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Failed to send message')));
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  String _formatTime(DateTime dateTime) =>
      DateFormat('h:mm a').format(dateTime);

  String _formatDateLabel(DateTime dateTime) {
    final now = DateTime.now();
    final date = DateTime(dateTime.year, dateTime.month, dateTime.day);
    final today = DateTime(now.year, now.month, now.day);
    if (date == today) return 'Today';
    if (date == today.subtract(const Duration(days: 1))) return 'Yesterday';
    return DateFormat('MMM d, yyyy').format(dateTime);
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _isNearBottom() {
    if (!_listController.hasClients) return true;
    final position = _listController.position;
    return (position.maxScrollExtent - position.pixels) < 80;
  }

  Widget _buildMessageList(String? currentUserId) {
    if (_messages.isEmpty) {
      return Center(
        child: Text(
          'Start the conversation about ${widget.productName}',
          style: AppDesignSystem.bodyMedium,
          textAlign: TextAlign.center,
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadMessages(),
      child: ListView.builder(
        controller: _listController,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        itemCount: _messages.length,
        itemBuilder: (context, index) {
          final message = _messages[index];
          final previous = index > 0 ? _messages[index - 1] : null;
          final showDayChip =
              previous == null ||
              !_isSameDay(previous.createdAt, message.createdAt);
          final isMe = message.senderId == currentUserId;

          return Column(
            children: [
              if (showDayChip)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.surfaceVariant,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _formatDateLabel(message.createdAt),
                      style: AppDesignSystem.bodySmall,
                    ),
                  ),
                ),
              Align(
                alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color:
                          message.type == 'product_reference'
                              ? Colors.transparent
                              : (isMe
                                  ? AppDesignSystem.primary
                                  : AppDesignSystem.surfaceVariant),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (message.type == 'product_reference' &&
                            message.productSnapshot != null)
                          ProductMessageCard(
                            product: message.productSnapshot!,
                            onTap: () => context.push('/product/${message.productSnapshot!.id}'),
                          )
                        else
                          Text(
                            message.text,
                            style: AppDesignSystem.bodyMedium.copyWith(
                              color:
                                  isMe
                                      ? AppDesignSystem.onPrimary
                                      : AppDesignSystem.onSurface,
                            ),
                          ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _formatTime(message.createdAt),
                              style: AppDesignSystem.bodySmall.copyWith(
                                color:
                                    isMe
                                        ? AppDesignSystem.onPrimary.withValues(
                                          alpha: 0.82,
                                        )
                                        : AppDesignSystem.onSurfaceVariant,
                              ),
                            ),
                            if (isMe) ...[
                              const SizedBox(width: 8),
                              Text(
                                message.isRead || message.readAt != null
                                    ? 'Seen'
                                    : 'Delivered',
                                style: AppDesignSystem.bodySmall.copyWith(
                                  color: AppDesignSystem.onPrimary.withValues(
                                    alpha: 0.82,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authServiceProvider);
    final titleName = _conversation?.sellerName ?? widget.sellerName;
    final title =
        titleName?.isNotEmpty == true ? 'Chat with $titleName' : 'Product Chat';
    final currentUserId = authState.user?.id;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title),
            Text(
              _conversation?.productName ?? widget.productName,
              style: AppDesignSystem.bodySmall.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => context.push('/chats'),
            icon: const Icon(Icons.forum_outlined),
            tooltip: 'All chats',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child:
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _error!,
                              style: AppDesignSystem.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton(
                              onPressed: () => _loadMessages(initial: true),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    )
                    : Stack(
                      children: [
                        _buildMessageList(currentUserId),
                        if (_isRefreshing)
                          const Positioned(
                            right: 12,
                            top: 8,
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                      ],
                    ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 2000,
                      decoration: InputDecoration(
                        hintText: widget.initialProduct != null
                            ? 'Ask about this product...'
                            : 'Write a message...',
                        counterText: '',
                      ),
                      enabled: authState.user != null && !_isSending,
                      focusNode: _focusNode,
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed:
                        _isSending
                            ? null
                            : authState.user != null
                            ? _sendMessage
                            : () => LoginPromotionalSheet.show(context),
                    icon:
                        _isSending
                            ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                            : const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
