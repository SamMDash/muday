import 'dart:async';
import 'dart:ui';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import 'package:zemen/core/design/app_design_system.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/chat/data/models/chat_message.dart';
import 'package:zemen/features/chat/services/chat_service.dart';
import 'package:zemen/features/chat/presentation/providers/chat_provider.dart';
import 'package:zemen/features/chat/presentation/widgets/product_message_card.dart';
import 'package:zemen/shared/widgets/login_promotional_sheet.dart';
import 'package:zemen/features/moderation/data/models/report_model.dart';
import 'package:zemen/features/moderation/presentation/widgets/report_content_dialog.dart';
import 'package:zemen/features/moderation/presentation/widgets/block_user_dialog.dart';
import 'package:zemen/core/web/web_layout_utils.dart';

class ProductChatScreen extends ConsumerStatefulWidget {
  final String? productId;
  final String sellerId;
  final String? buyerId;
  final String productName;
  final String? sellerName;
  final ProductSnapshot? initialProduct;

  const ProductChatScreen({
    super.key,
    this.productId,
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
  Timer? _fallbackRefreshTimer;
  RealtimeChannel? _conversationChannel;
  StreamSubscription<List<ChatMessage>>? _cachedMessagesSubscription;
  bool _isLoadingMessages = false;
  bool _refreshQueued = false;
  List<ChatMessage> _messages = const [];
  ChatConversationSummary? _conversation;
  bool _isLoading = true;
  bool _isRefreshing = false;
  bool _isSending = false;
  String? _error;
  String? _resolvedSellerId;
  String? _resolvedBuyerId;

  late final ChatService _chatService;

  @override
  void initState() {
    super.initState();
    _chatService = ref.read(chatServiceProvider);
    _bootstrapConversation();
    // Realtime is the primary delivery path. This low-frequency refresh is a
    // recovery path for temporary socket disconnects, not normal polling.
    _fallbackRefreshTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      _loadMessages(silent: true);
    });
    if (widget.initialProduct != null) {
      _focusNode.requestFocus();
    }
  }

  @override
  void dispose() {
    _fallbackRefreshTimer?.cancel();
    _cachedMessagesSubscription?.cancel();
    final channel = _conversationChannel;
    if (channel != null) {
      unawaited(_chatService.disposeConversationChannel(channel));
    }
    _controller.dispose();
    _listController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _retryMessage(String messageId) async {
    try {
      await _chatService.retryMessage(messageId);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not retry this message yet.')),
      );
    }
  }

  void _handleCachedMessages(List<ChatMessage> cached) {
    if (!mounted || cached.isEmpty) return;
    setState(() {
      _messages = _mergeMessages(_messages, cached);
    });
  }

  void _subscribeToConversation() {
    final previous = _conversationChannel;
    if (previous != null) {
      unawaited(_chatService.disposeConversationChannel(previous));
    }
    _conversationChannel = _chatService.subscribeToConversationChanges(
      productId: widget.productId,
      onChange: () {
        if (mounted) _loadMessages(silent: true);
      },
    );
  }

  Future<void> _bootstrapConversation() async {
    try {
      final summary = await _chatService.getConversationSummary(
        productId: widget.productId,
        sellerId: widget.sellerId,
        buyerId: widget.buyerId,
      );

      if (!mounted) return;

      if (summary != null) {
        setState(() {
          _conversation = summary;
          _resolvedSellerId = summary.sellerId;
          _resolvedBuyerId = summary.buyerId;
        });
      } else {
        // Fallback if summary is null
        _handleBootstrapFallback();
      }
    } catch (_) {
      _handleBootstrapFallback();
    }

    _cachedMessagesSubscription = _chatService.watchCachedMessages(
      productId: widget.productId,
      sellerId: _resolvedSellerId,
      buyerId: _resolvedBuyerId,
    ).listen(_handleCachedMessages);
    _subscribeToConversation();
    await _loadMessages(initial: true);

    // Auto-send product context if provided and not already resent
    if (widget.initialProduct != null && mounted) {
      final isDuplicate = _messages.any(
        (message) =>
            message.type == 'product_reference' &&
            (message.productId == widget.initialProduct!.id ||
                message.productSnapshot?.id == widget.initialProduct!.id),
      );

      if (!isDuplicate) {
        _sendProductContext();
      }
    }
  }

  void _handleBootstrapFallback() {
    if (widget.sellerId.trim().isNotEmpty) {
      _resolvedSellerId = widget.sellerId.trim();
    }
    final buyerId = widget.buyerId;
    if (buyerId != null && buyerId.trim().isNotEmpty) {
      _resolvedBuyerId = buyerId.trim();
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
    if (_isLoadingMessages) {
      _refreshQueued = true;
      return;
    }
    _isLoadingMessages = true;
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
      final hasUnreadFromOther = merged.any(
        (msg) => !msg.isRead && msg.senderId != currentUserId,
      );

      if (hasUnreadFromOther) {
        try {
          final updatedIds = await _chatService.markMessagesRead(
            productId: widget.productId,
            sellerId: _resolvedSellerId,
            buyerId: _resolvedBuyerId,
          );
          if (mounted && updatedIds.isNotEmpty) {
            final updatedAt = DateTime.now().toUtc();
            final updatedIdSet = updatedIds.toSet();
            setState(() {
              _messages = _messages
                  .map(
                    (message) => updatedIdSet.contains(message.id)
                        ? message.copyWith(isRead: true, readAt: updatedAt)
                        : message,
                  )
                  .toList();
            });
          }
        } catch (_) {
          // Read receipts are server-authoritative. A failed/offline receipt
          // must not turn a successfully hydrated local conversation into an
          // error screen; the next connected refresh will retry the update.
        }
        await ref.read(chatProvider.notifier).fetchUnreadCount();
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
    } finally {
      _isLoadingMessages = false;
      if (_refreshQueued && mounted) {
        _refreshQueued = false;
        _loadMessages(silent: true);
      }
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
        padding: EdgeInsets.fromLTRB(AppDesignSystem.getResponsivePadding(context).left, 12, AppDesignSystem.getResponsivePadding(context).left, 16),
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
                      color: AppDesignSystem.surface.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
                      ),
                    ),
                    child: Text(
                      _formatDateLabel(message.createdAt),
                      style: AppDesignSystem.bodySmall.copyWith(
                        color: AppDesignSystem.heading,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              Align(
                alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: WebLayout.isDesktopWeb(context) ? 560 : 320),
                  child: GestureDetector(
                    onLongPress: () {
                      showModalBottomSheet(
                        context: context,
                        builder:
                            (ctx) => SafeArea(
                              child: Wrap(
                                children: [
                                  if (!isMe)
                                    ListTile(
                                      leading: Icon(
                                        Icons.flag_outlined,
                                        color: AppDesignSystem.warning,
                                      ),
                                      title: const Text('Report Message'),
                                      onTap: () {
                                        Navigator.pop(ctx);
                                        showReportContentDialog(
                                          context,
                                          targetId: message.id,
                                          contentType:
                                              ReportContentType.chatMessage,
                                          contentTitle:
                                              message.text.isNotEmpty
                                                  ? message.text
                                                  : 'Media/Reference',
                                        );
                                      },
                                    ),
                                  if (message.text.isNotEmpty)
                                    ListTile(
                                      leading: const Icon(Icons.copy_outlined),
                                      title: const Text('Copy Text'),
                                      onTap: () async {
                                        Navigator.pop(ctx);
                                        await Clipboard.setData(
                                          ClipboardData(text: message.text),
                                        );
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text('Message copied to clipboard'),
                                          ),
                                        );
                                      },
                                    ),
                                ],
                              ),
                            ),
                      );
                    },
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
                                    ? AppDesignSystem.warmGold.withValues(
                                      alpha: 0.9,
                                    )
                                    : AppDesignSystem.surface.withValues(alpha: 0.92)),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color:
                              isMe
                                  ? AppDesignSystem.warmGold.withValues(
                                    alpha: 0.3,
                                  )
                                  : AppDesignSystem.warmGold.withValues(
                                    alpha: 0.1,
                                  ),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (message.type == 'product_reference' &&
                              message.productSnapshot != null)
                            ProductMessageCard(
                              product: message.productSnapshot!,
                              onTap:
                                  () => context.push(
                                    '/product/${message.productSnapshot!.id}',
                                  ),
                            )
                          else
                            Text(
                              message.text,
                              style: AppDesignSystem.bodyMedium.copyWith(
                                color:
                                    isMe
                                        ? AppDesignSystem.heading
                                        : AppDesignSystem.heading,
                                fontWeight:
                                    isMe ? FontWeight.w600 : FontWeight.normal,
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
                                          ? AppDesignSystem.onPrimary
                                              .withValues(alpha: 0.82)
                                          : AppDesignSystem.onSurfaceVariant,
                                ),
                              ),
                              if (isMe) ...[
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: message.isFailed
                                      ? () => _retryMessage(message.id)
                                      : null,
                                  child: Text(
                                    message.isPending
                                        ? 'Sending…'
                                        : message.isFailed
                                            ? 'Tap to retry'
                                            : message.isRead || message.readAt != null
                                                ? 'Seen'
                                                : 'Sent',
                                    style: AppDesignSystem.bodySmall.copyWith(
                                      color: AppDesignSystem.onPrimary.withValues(
                                        alpha: 0.82,
                                      ),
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
      backgroundColor: AppDesignSystem.background,
      body: Column(
            children: [
              _buildAppBar(title, titleName),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 880),
                    child: Column(
                      children: [
                        Expanded(
                          child:
                              _isLoading
                                  ? Center(
                                    child: CircularProgressIndicator(
                                      color: AppDesignSystem.warmGold,
                                    ),
                                  )
                                  : _error != null
                                  ? Center(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            _error!,
                                            style: AppDesignSystem.bodyMedium
                                                .copyWith(
                                                  color: AppDesignSystem.heading,
                                                ),
                                            textAlign: TextAlign.center,
                                          ),
                                          const SizedBox(height: 10),
                                          OutlinedButton(
                                            onPressed:
                                                () => _loadMessages(initial: true),
                                            style: OutlinedButton.styleFrom(
                                              side: BorderSide(
                                                color: AppDesignSystem.warmGold,
                                              ),
                                            ),
                                            child: Text(
                                              'Retry',
                                              style: TextStyle(
                                                color: AppDesignSystem.heading,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                  : Stack(
                                    children: [
                                      _buildMessageList(currentUserId),
                                      if (_isRefreshing)
                                        Positioned(
                                          right: 12,
                                          top: 8,
                                          child: SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: AppDesignSystem.warmGold,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                        ),
                        _buildInputArea(authState),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
    );
  }

  Widget _buildAppBar(String title, String? titleName) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
          decoration: BoxDecoration(
            color: AppDesignSystem.surface.withValues(alpha: 0.88),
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
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppDesignSystem.titleMedium.copyWith(
                    color: AppDesignSystem.heading,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  _conversation?.productName ?? widget.productName,
                  style: AppDesignSystem.labelSmall.copyWith(
                    color: AppDesignSystem.warmGold,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                onPressed: () => context.push('/chats'),
                icon: Icon(
                  Icons.forum_outlined,
                  color: AppDesignSystem.heading,
                ),
                tooltip: 'All chats',
              ),
              PopupMenuButton<String>(
                icon: Icon(
                  Icons.more_vert,
                  color: AppDesignSystem.heading,
                ),
                tooltip: 'Chat Options',
                onSelected: (value) async {
                  final targetSellerId = _resolvedSellerId ?? widget.sellerId;
                  final currentUserId = ref.read(authServiceProvider).user?.id;
                  final otherParticipantId = currentUserId == targetSellerId
                      ? (_resolvedBuyerId ?? widget.buyerId)
                      : targetSellerId;
                  final otherParticipantName = currentUserId == targetSellerId
                      ? (_conversation?.buyerName ?? 'Buyer')
                      : (titleName ?? 'Seller');
                  if (value == 'report') {
                    final reportTargetId = currentUserId == targetSellerId
                        ? otherParticipantId
                        : targetSellerId;
                    if (reportTargetId == null || reportTargetId.trim().isEmpty ||
                        reportTargetId == currentUserId) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('The other participant could not be identified.')),
                      );
                      return;
                    }
                    await showReportContentDialog(
                      context,
                      targetId: reportTargetId,
                      contentType: currentUserId == targetSellerId
                          ? ReportContentType.user
                          : ReportContentType.seller,
                      contentTitle: otherParticipantName,
                    );
                  } else if (value == 'block') {
                    if (currentUserId == null ||
                        otherParticipantId == null ||
                        otherParticipantId.trim().isEmpty ||
                        otherParticipantId == currentUserId) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('The other participant could not be identified.')),
                      );
                      return;
                    }
                    final blocked = await showBlockUserDialog(
                      context,
                      userId: otherParticipantId,
                      userName: otherParticipantName,
                    );
                    if (blocked == true && mounted) {
                      context.pop();
                    }
                  }
                },
                itemBuilder:
                    (context) => [
                      PopupMenuItem(
                        value: 'report',
                        child: Row(
                          children: [
                            Icon(
                              Icons.flag_outlined,
                              color: AppDesignSystem.warning,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              ref.read(authServiceProvider).user?.id ==
                                      (_resolvedSellerId ?? widget.sellerId)
                                  ? 'Report Buyer'
                                  : 'Report Seller',
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'block',
                        child: Row(
                          children: [
                            Icon(
                              Icons.block_outlined,
                              color: AppDesignSystem.error,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              ref.read(authServiceProvider).user?.id ==
                                      (_resolvedSellerId ?? widget.sellerId)
                                  ? 'Block Buyer'
                                  : 'Block Seller',
                            ),
                          ],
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

  Widget _buildInputArea(AuthState authState) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: AppDesignSystem.surface.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
                border: Border.all(
                  color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 4000,
                      style: AppDesignSystem.bodyMedium.copyWith(
                        color: AppDesignSystem.heading,
                      ),
                      decoration: InputDecoration(
                        hintText:
                            widget.initialProduct != null
                                ? 'Ask about this product...'
                                : 'Write a message...',
                        hintStyle: TextStyle(
                          color: AppDesignSystem.heading.withValues(
                            alpha: 0.4,
                          ),
                        ),
                        counterText: '',
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                      enabled: authState.user != null && !_isSending,
                      focusNode: _focusNode,
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppDesignSystem.warmGold, AppDesignSystem.primaryVariant],
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppDesignSystem.warmGold.withValues(
                            alpha: 0.2,
                          ),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: IconButton(
                      onPressed:
                          _isSending
                              ? null
                              : authState.user != null
                              ? _sendMessage
                              : () => LoginPromotionalSheet.show(context),
                      icon:
                          _isSending
                              ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppDesignSystem.heading,
                                ),
                              )
                              : Icon(
                                Icons.send_rounded,
                                color: AppDesignSystem.heading,
                              ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
