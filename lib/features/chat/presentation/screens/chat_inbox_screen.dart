import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/design/muday_brand_tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/chat/data/models/chat_message.dart';
import 'package:zemen/features/chat/services/chat_service.dart';
import 'package:zemen/features/chat/presentation/providers/chat_provider.dart';
import 'package:zemen/shared/widgets/login_promotional_sheet.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

class ChatInboxScreen extends ConsumerStatefulWidget {
  const ChatInboxScreen({super.key});

  @override
  ConsumerState<ChatInboxScreen> createState() => _ChatInboxScreenState();
}

class _ChatInboxScreenState extends ConsumerState<ChatInboxScreen> {
  final List<ChatConversationSummary> _conversations = [];
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _unreadOnly = false;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;
  int _page = 1;
  bool _hasMore = true;
  bool _isRefreshingRealtime = false;
  bool _refreshQueued = false;
  int _inboxGeneration = 0;
  String? _activeUserId;
  RealtimeChannel? _inboxChannel;
  StreamSubscription<List<ChatConversationSummary>>? _cachedInboxSubscription;
  Timer? _realtimeRefreshDebounce;

  late final ChatService _chatService;

  @override
  void initState() {
    super.initState();
    _chatService = ref.read(chatServiceProvider);
    _activeUserId = ref.read(authServiceProvider).user?.id;
    _cachedInboxSubscription = _chatService.watchCachedConversations().listen(
      _handleCachedInboxSnapshot,
    );
    if (_activeUserId != null) _subscribeToInbox(_activeUserId!);
    _loadConversations(initial: true);
  }

  void _handleCachedInboxSnapshot(
    List<ChatConversationSummary> cached,
  ) {
    if (!mounted ||
        _activeUserId == null ||
        ref.read(authServiceProvider).user?.id != _activeUserId) {
      return;
    }
    // Do not replace a cold-cache loading state with an empty placeholder;
    // the first server fetch will decide whether the inbox is truly empty.
    if (cached.isEmpty && _isLoading) return;

    setState(() {
      if (cached.isEmpty) {
        _conversations.clear();
        return;
      }
      // Keep already loaded older pages while replacing entries that received
      // a newer durable delta snapshot.
      final merged = <String, ChatConversationSummary>{
        for (final item in _conversations) item.conversationId: item,
        for (final item in cached) item.conversationId: item,
      }.values.toList()
        ..sort((a, b) => (b.lastMessageCreatedAt ?? DateTime(0)).compareTo(
          a.lastMessageCreatedAt ?? DateTime(0),
        ));
      _conversations
        ..clear()
        ..addAll(merged);
      _isLoading = false;
    });
  }

  void _subscribeToInbox(String userId) {
    _inboxChannel = _chatService.subscribeToInboxChanges(
      userId: userId,
      onChange: _handleRealtimeMessage,
    );
  }

  @override
  void dispose() {
    _realtimeRefreshDebounce?.cancel();
    _searchController.dispose();
    _cachedInboxSubscription?.cancel();
    final channel = _inboxChannel;
    if (channel != null) {
      unawaited(_chatService.disposeConversationChannel(channel));
    }
    super.dispose();
  }

  void _handleRealtimeMessage() {
    _realtimeRefreshDebounce?.cancel();
    _realtimeRefreshDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      if (_isLoading || _isLoadingMore || _isRefreshingRealtime) {
        _refreshQueued = true;
        return;
      }
      unawaited(_refreshLatestConversations());
    });
  }

  Future<void> _refreshLatestConversations() async {
    if (!mounted) return;
    if (_isLoading || _isLoadingMore || _isRefreshingRealtime) {
      _refreshQueued = true;
      return;
    }

    final requestUserId = ref.read(authServiceProvider).user?.id;
    final requestGeneration = _inboxGeneration;
    if (requestUserId == null) return;
    _isRefreshingRealtime = true;
    try {
      final latest = await _chatService.getConversations(page: 1, limit: 20);
      if (!mounted ||
          requestGeneration != _inboxGeneration ||
          requestUserId != ref.read(authServiceProvider).user?.id) {
        return;
      }
      final latestIds = latest.map((item) => item.conversationId).toSet();
      final older = _conversations.where(
        (item) => !latestIds.contains(item.conversationId),
      );
      final merged = <String, ChatConversationSummary>{
        for (final item in latest) item.conversationId: item,
        for (final item in older) item.conversationId: item,
      }.values.toList()
        ..sort((a, b) => (b.lastMessageCreatedAt ?? DateTime(0)).compareTo(
          a.lastMessageCreatedAt ?? DateTime(0),
        ));
      setState(() {
        _conversations
          ..clear()
          ..addAll(merged);
        _hasMore = latest.length >= 20 || older.isNotEmpty;
      });
      await ref.read(chatProvider.notifier).fetchUnreadCount();
    } catch (_) {
      // Preserve the current snapshot; a later event or pull-to-refresh retries.
    } finally {
      if (requestGeneration == _inboxGeneration) {
        _isRefreshingRealtime = false;
        _drainQueuedRealtimeRefresh();
      }
    }
  }

  void _drainQueuedRealtimeRefresh() {
    if (!_refreshQueued ||
        !mounted ||
        _isLoading ||
        _isLoadingMore ||
        _isRefreshingRealtime) {
      return;
    }
    _refreshQueued = false;
    unawaited(_refreshLatestConversations());
  }

  void _handleAccountChange(String? userId) {
    if (userId == _activeUserId || !mounted) return;
    _activeUserId = userId;
    _inboxGeneration++;
    _realtimeRefreshDebounce?.cancel();
    _isRefreshingRealtime = false;
    _refreshQueued = false;

    final previous = _inboxChannel;
    _inboxChannel = null;
    if (previous != null) {
      unawaited(_chatService.disposeConversationChannel(previous));
    }

    setState(() {
      _conversations.clear();
      _page = 1;
      _hasMore = true;
      _isLoading = userId != null;
      _isLoadingMore = false;
      _error = null;
    });

    if (userId != null) {
      _subscribeToInbox(userId);
      unawaited(_loadConversations(initial: true));
    }
  }

  Future<void> _loadConversations({bool initial = false}) async {
    if (!mounted) return;
    final requestUserId = ref.read(authServiceProvider).user?.id;
    final requestGeneration = _inboxGeneration;
    if (requestUserId == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }
    if (initial) {
      setState(() {
        _isLoading = true;
        _error = null;
        _page = 1;
        _hasMore = true;
      });
      await ref.read(chatProvider.notifier).fetchUnreadCount();
      if (!mounted ||
          requestGeneration != _inboxGeneration ||
          requestUserId != ref.read(authServiceProvider).user?.id) return;

      // Hydrate the last committed account-owned inbox before the remote
      // reconciliation completes. A cold cache keeps the normal loading UI.
      final cached = await _chatService.getCachedConversations(limit: 20);
      if (!mounted ||
          requestGeneration != _inboxGeneration ||
          requestUserId != ref.read(authServiceProvider).user?.id) return;
      if (cached.isNotEmpty) {
        setState(() {
          _conversations
            ..clear()
            ..addAll(cached);
          _isLoading = false;
          _error = null;
        });
      }
    }

    try {
      final conversations = await _chatService.getConversations(
        page: _page,
        limit: 20,
      );

      if (!mounted ||
          requestGeneration != _inboxGeneration ||
          requestUserId != ref.read(authServiceProvider).user?.id) return;
      setState(() {
        final merged = <String, ChatConversationSummary>{
          if (!initial)
            for (final item in _conversations)
              item.conversationId: item,
          for (final item in conversations)
            item.conversationId: item,
        }.values.toList()
          ..sort((a, b) => (b.lastMessageCreatedAt ?? DateTime(0)).compareTo(
            a.lastMessageCreatedAt ?? DateTime(0),
          ));
        _conversations
          ..clear()
          ..addAll(merged);
        _isLoading = false;
        _isLoadingMore = false;
        _error = null;
        _hasMore = conversations.length >= 20;
      });
      _drainQueuedRealtimeRefresh();
    } catch (_) {
      if (!mounted ||
          requestGeneration != _inboxGeneration ||
          requestUserId != ref.read(authServiceProvider).user?.id) return;
      setState(() {
        _isLoading = false;
        _isLoadingMore = false;
        _error = 'Failed to load your conversations';
      });
      _drainQueuedRealtimeRefresh();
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

  Future<void> _openConversation(ChatConversationSummary item) async {
    if (item.productId.isEmpty) {
      await context.push(
        '/seller/${item.sellerId}/chat',
        extra: {
          'sellerId': item.sellerId,
          'buyerId': item.buyerId,
          'sellerName': item.sellerName ?? item.buyerName,
        },
      );
      await _loadConversations(initial: true);
      return;
    }

    await context.push(
      '/product/${item.productId}/chat',
      extra: {
        'sellerId': item.sellerId,
        'buyerId': item.buyerId,
        'productName': item.productName,
        'sellerName': item.sellerName ?? '',
      },
    );
    await _loadConversations(initial: true);
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authServiceProvider);
    ref.listen(authServiceProvider, (previous, next) {
      final nextUserId = next.user?.id;
      if (nextUserId != _activeUserId) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _handleAccountChange(nextUserId);
        });
      }
    });
    final unreadCount = ref.watch(chatProvider).unreadCount;

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      body: Column(
            children: [
              _buildAppBar(unreadCount),
              Expanded(
                child:
                    !authState.isAuthenticated
                        ? _buildUnauthenticatedView()
                        : _buildInboxContent(),
              ),
            ],
          ),
    );
  }

  Widget _buildAppBar(int unreadCount) {
    return Container(
      padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
      color: Colors.transparent,
      child: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: true,
        centerTitle: true,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Messages',
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.heading,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
            if (unreadCount > 0) ...[
              const SizedBox(width: 8),
              _UnreadBadge(count: unreadCount),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildUnauthenticatedView() {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.getResponsivePadding(context).left, vertical: 20),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: const EdgeInsets.all(AppDesignSystem.space2XL),
              decoration: BoxDecoration(
                color: AppDesignSystem.surface.withValues(alpha: 0.88),
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
                border: Border.all(
                  color: AppDesignSystem.warmGold.withValues(alpha: 0.25),
                  width: 1.5,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppDesignSystem.spaceLG),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.chat_bubble_outline,
                      size: 56,
                      color: AppDesignSystem.warmGold,
                    ),
                  ),
                  const SizedBox(height: AppDesignSystem.spaceXL),
                  Text(
                    'Sign in to view your chats',
                    style: AppDesignSystem.titleLarge.copyWith(
                      color: AppDesignSystem.heading,
                      fontWeight: FontWeight.w800,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppDesignSystem.spaceMD),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppDesignSystem.warmGold, AppDesignSystem.primaryVariant],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: AppDesignSystem.warmGold.withValues(
                              alpha: 0.2,
                            ),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: () => LoginPromotionalSheet.show(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Sign In',
                          style: AppDesignSystem.labelLarge.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppDesignSystem.heading,
                          ),
                        ),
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

  Widget _buildInboxContent() {
    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(color: AppDesignSystem.warmGold),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _error!,
              style: AppDesignSystem.bodyMedium.copyWith(
                color: AppDesignSystem.heading,
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => _loadConversations(initial: true),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppDesignSystem.warmGold),
              ),
              child: Text(
                'Retry',
                style: TextStyle(color: AppDesignSystem.heading),
              ),
            ),
          ],
        ),
      );
    }

    if (_conversations.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.forum_outlined,
              size: 64,
              color: AppDesignSystem.warmGold.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'No conversations yet',
              style: AppDesignSystem.bodyLarge.copyWith(
                color: AppDesignSystem.heading.withValues(alpha: 0.7),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Start a conversation from a product page.',
              style: AppDesignSystem.bodySmall.copyWith(
                color: AppDesignSystem.onSurfaceSecondary,
              ),
            ),
          ],
        ),
      );
    }

    final isDesktop = WebLayout.isDesktopWeb(context);
    final unreadConversationCount =
        _conversations.where((item) => item.unreadCount > 0).length;
    final query = _searchQuery.trim().toLowerCase();
    final filteredConversations = _conversations.where((item) {
      if (_unreadOnly && item.unreadCount == 0) return false;
      if (query.isEmpty) return true;
      final name = item.isCurrentUserSeller
          ? (item.buyerName ?? 'Buyer')
          : (item.sellerName ?? 'Seller');
      return name.toLowerCase().contains(query) ||
          item.productName.toLowerCase().contains(query) ||
          (item.lastMessageText ?? '').toLowerCase().contains(query);
    }).toList(growable: false);

    final listView = ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 12),
      shrinkWrap: isDesktop,
      physics: isDesktop
          ? const NeverScrollableScrollPhysics()
          : const AlwaysScrollableScrollPhysics(),
      itemCount: filteredConversations.isEmpty
          ? 1 + (_isLoadingMore ? 1 : 0)
          : filteredConversations.length + (_isLoadingMore ? 1 : 0),
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (filteredConversations.isEmpty && index == 0) {
          return SizedBox(
            height: 220,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.search_off_rounded,
                    size: 42,
                    color: AppDesignSystem.onSurfaceSecondary,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _unreadOnly ? 'No unread conversations' : 'No matching chats',
                    style: AppDesignSystem.bodyLarge.copyWith(
                      color: AppDesignSystem.heading,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _unreadOnly
                        ? 'You are all caught up.'
                        : 'Try another name, product or message.',
                    style: AppDesignSystem.bodySmall.copyWith(
                      color: AppDesignSystem.onSurfaceSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        if (_isLoadingMore && index == filteredConversations.length) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: CircularProgressIndicator(
                color: AppDesignSystem.warmGold,
                strokeWidth: 2,
              ),
            ),
          );
        }
        return _buildConversationCard(filteredConversations[index]);
      },
    );

    if (isDesktop) {
      return SingleChildScrollView(
        child: Column(
          children: [
            WebLayout.constrain(
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 880),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'MESSAGES',
                          style: AppDesignSystem.titleMedium.copyWith(
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.5,
                            color: AppDesignSystem.heading,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_conversations.length} conversations · $unreadConversationCount unread',
                          style: AppDesignSystem.bodySmall.copyWith(
                            color: AppDesignSystem.onSurfaceSecondary,
                          ),
                        ),
                        const SizedBox(height: 18),
                        _buildInboxControls(unreadConversationCount),
                        listView,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const WebFooter(),
          ],
        ),
      );
    }

    return Column(
      children: [
        _buildInboxControls(unreadConversationCount),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _loadConversations(initial: true),
            color: AppDesignSystem.warmGold,
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification.metrics.pixels >=
                    notification.metrics.maxScrollExtent - 180) {
                  _loadMore();
                }
                return false;
              },
              child: listView,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInboxControls(int unreadConversationCount) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _searchQuery = value),
            textInputAction: TextInputAction.search,
            style: AppDesignSystem.bodyMedium.copyWith(
              color: AppDesignSystem.heading,
            ),
            decoration: InputDecoration(
              hintText: 'Search people, products or messages',
              hintStyle: AppDesignSystem.bodySmall.copyWith(
                color: AppDesignSystem.onSurfaceSecondary,
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                color: AppDesignSystem.onSurfaceSecondary,
              ),
              suffixIcon: _searchQuery.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                      icon: Icon(
                        Icons.close_rounded,
                        color: AppDesignSystem.onSurfaceSecondary,
                      ),
                    ),
              filled: true,
              fillColor: (Theme.of(context).brightness == Brightness.dark
                      ? MudayBrandTokens.champagne
                      : MudayBrandTokens.antiqueGold)
                  .withValues(
                    alpha: Theme.of(context).brightness == Brightness.dark
                        ? 0.13
                        : 0.12,
                  ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 15,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              ChoiceChip(
                label: const Text('All chats'),
                selected: !_unreadOnly,
                onSelected: (_) => setState(() => _unreadOnly = false),
                selectedColor: AppDesignSystem.warmGold.withValues(alpha: 0.22),
                labelStyle: AppDesignSystem.labelMedium.copyWith(
                  color: AppDesignSystem.heading,
                  fontWeight: FontWeight.w700,
                ),
                side: BorderSide(color: AppDesignSystem.outlineVariant),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: Text('Unread · $unreadConversationCount'),
                selected: _unreadOnly,
                onSelected: (_) => setState(() => _unreadOnly = true),
                selectedColor: AppDesignSystem.warmGold.withValues(alpha: 0.22),
                labelStyle: AppDesignSystem.labelMedium.copyWith(
                  color: AppDesignSystem.heading,
                  fontWeight: FontWeight.w700,
                ),
                side: BorderSide(color: AppDesignSystem.outlineVariant),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildConversationCard(ChatConversationSummary item) {
    final lastMessage =
        item.lastMessageText?.trim().isNotEmpty == true
            ? item.lastMessageText!.trim()
            : 'No messages yet';
    final name =
        item.isCurrentUserSeller
            ? (item.buyerName ?? 'Buyer')
            : (item.sellerName ?? 'Seller');

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: (Theme.of(context).brightness == Brightness.dark
                    ? MudayBrandTokens.champagne
                    : MudayBrandTokens.antiqueGold)
                .withValues(
                  alpha: Theme.of(context).brightness == Brightness.dark
                      ? 0.13
                      : 0.12,
                ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: item.unreadCount > 0
                  ? AppDesignSystem.warmGold.withValues(alpha: 0.3)
                  : (Theme.of(context).brightness == Brightness.dark
                      ? MudayBrandTokens.champagne
                      : MudayBrandTokens.bronze).withValues(alpha: 0.20),
              width: item.unreadCount > 0 ? 1.5 : 1,
            ),
          ),
          child: ListTile(
              onTap: () => _openConversation(item),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading:
                  item.productThumbnailUrl?.trim().isNotEmpty == true
                      ? ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: CachedNetworkImage(
                          imageUrl: normalizeImageUrlForDisplay(
                            item.productThumbnailUrl!,
                          ),
                          width: 54,
                          height: 54,
                          fit: BoxFit.contain,
                          color: AppDesignSystem.surfaceContainer,
                          colorBlendMode: BlendMode.dstOver,
                          errorWidget:
                              (context, url, error) => _buildAvatar(name),
                        ),
                      )
                      : _buildAvatar(name),
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppDesignSystem.bodyLarge.copyWith(
                        fontWeight:
                            item.unreadCount > 0
                                ? FontWeight.w800
                                : FontWeight.w600,
                        color: AppDesignSystem.heading,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _formatTimestamp(item.lastMessageCreatedAt),
                    style: AppDesignSystem.bodySmall.copyWith(
                      color: AppDesignSystem.heading.withValues(alpha: 0.6),
                      fontSize: 11,
                    ),
                  ),
                  if (item.unreadCount > 0) ...[
                    const SizedBox(width: 8),
                    _UnreadBadge(count: item.unreadCount),
                  ],
                ],
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 2),
                  Text(
                    item.productName.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppDesignSystem.labelSmall.copyWith(
                      color: AppDesignSystem.warmGold,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppDesignSystem.bodyMedium.copyWith(
                            color: AppDesignSystem.heading.withValues(
                              alpha: item.unreadCount > 0 ? 0.9 : 0.6,
                            ),
                            fontWeight:
                                item.unreadCount > 0
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                          ),
                        ),
                      ),

                    ],
                  ),
                ],
              ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar(String name) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppDesignSystem.warmGold.withValues(alpha: 0.12),
        border: Border.all(
          color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
        ),
      ),
      child: CircleAvatar(
        backgroundColor: Colors.transparent,
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : 'U',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            color: AppDesignSystem.heading,
          ),
        ),
      ),
    );
  }
}

class _UnreadBadge extends StatelessWidget {
  final int count;

  const _UnreadBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppDesignSystem.error,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
