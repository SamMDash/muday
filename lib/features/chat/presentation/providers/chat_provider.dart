import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/chat/data/models/chat_message.dart';
import 'package:zemen/features/chat/services/chat_service.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;

final chatProvider = StateNotifierProvider<ChatNotifier, ChatState>((ref) {
  final service = ref.watch(chatServiceProvider);
  final notifier = ChatNotifier(service, ref);
  ref.listen<AuthState>(authServiceProvider, (previous, next) {
    if (!next.isAuthenticated || previous?.user?.id != next.user?.id) {
      notifier.reset();
      if (next.isAuthenticated) {
        notifier.fetchUnreadCount();
        notifier._startRealtimeSubscription();
        notifier._startCachedUnreadSubscription();
        notifier._startPolling();
      }
    }
  });
  if (ref.read(authServiceProvider).isAuthenticated) {
    notifier.initialize();
  }
  return notifier;
});

class ChatState {
  final List<ChatConversationSummary> conversations;
  final int unreadCount;
  final bool isLoading;
  final String? error;

  const ChatState({
    this.conversations = const [],
    this.unreadCount = 0,
    this.isLoading = false,
    this.error,
  });

  ChatState copyWith({
    List<ChatConversationSummary>? conversations,
    int? unreadCount,
    bool? isLoading,
    String? error,
  }) {
    return ChatState(
      conversations: conversations ?? this.conversations,
      unreadCount: unreadCount ?? this.unreadCount,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class ChatNotifier extends StateNotifier<ChatState> {
  final ChatService _service;
  final Ref _ref;
  Timer? _pollTimer;
  RealtimeChannel? _messageChannel;
  StreamSubscription<int>? _cachedUnreadSubscription;
  int _fetchGeneration = 0;

  ChatNotifier(this._service, this._ref) : super(const ChatState());

  void initialize() {
    fetchUnreadCount();
    _startRealtimeSubscription();
    _startCachedUnreadSubscription();
    _startPolling();
  }

  void _startCachedUnreadSubscription() {
    _cachedUnreadSubscription?.cancel();
    final ownerId = _ref.read(authServiceProvider).user?.id;
    if (ownerId == null) return;
    _cachedUnreadSubscription = _service.watchCachedUnreadCount().listen((count) {
      if (!mounted ||
          _ref.read(authServiceProvider).user?.id != ownerId ||
          !_ref.read(authServiceProvider).isAuthenticated) {
        return;
      }
      state = state.copyWith(unreadCount: count, isLoading: false);
    });
  }

  void _startRealtimeSubscription() {
    _messageChannel?.unsubscribe();
    final authState = _ref.read(authServiceProvider);
    if (!authState.isAuthenticated) return;

    _messageChannel = _service.subscribeToMessageChanges(
      onChange: fetchUnreadCount,
    );
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      fetchUnreadCount();
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _messageChannel?.unsubscribe();
    _cachedUnreadSubscription?.cancel();
    super.dispose();
  }

  Future<void> fetchUnreadCount() async {
    final authState = _ref.read(authServiceProvider);
    final ownerId = authState.user?.id;
    if (!authState.isAuthenticated || ownerId == null ||
        Supabase.instance.client.auth.currentUser?.id != ownerId ||
        Supabase.instance.client.auth.currentSession == null) {
      reset();
      return;
    }

    // Ignore stale responses when auth changes or requests overlap.
    final generation = ++_fetchGeneration;
    bool isCurrentRequest() =>
        mounted &&
        generation == _fetchGeneration &&
        _ref.read(authServiceProvider).isAuthenticated &&
        _ref.read(authServiceProvider).user?.id == ownerId &&
        Supabase.instance.client.auth.currentUser?.id == ownerId;
    try {
      final totalUnread = await _service.getUnreadCount();
      if (!isCurrentRequest()) return;

      state = state.copyWith(
        unreadCount: totalUnread,
        isLoading: false,
        error: null,
      );
    } catch (e) {
      if (!isCurrentRequest()) return;
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void reset() {
    _fetchGeneration++;
    _pollTimer?.cancel();
    _messageChannel?.unsubscribe();
    _messageChannel = null;
    _cachedUnreadSubscription?.cancel();
    _cachedUnreadSubscription = null;
    state = const ChatState();
  }
}
