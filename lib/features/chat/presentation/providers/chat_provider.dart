import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/chat/data/models/chat_message.dart';
import 'package:zemen/features/chat/services/chat_service.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final chatProvider = StateNotifierProvider<ChatNotifier, ChatState>((ref) {
  final service = ref.watch(chatServiceProvider);
  return ChatNotifier(service, ref);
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
  int _fetchGeneration = 0;

  ChatNotifier(this._service, this._ref) : super(const ChatState());

  void initialize() {
    fetchUnreadCount();
    _startRealtimeSubscription();
    _startPolling();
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
    super.dispose();
  }

  Future<void> fetchUnreadCount() async {
    final authState = _ref.read(authServiceProvider);
    if (!authState.isAuthenticated) {
      state = const ChatState();
      return;
    }

    // Ignore stale responses when realtime events and screen navigation
    // trigger overlapping refreshes.
    final generation = ++_fetchGeneration;
    try {
      final totalUnread = await _service.getUnreadCount();
      if (generation != _fetchGeneration) return;

      state = state.copyWith(
        unreadCount: totalUnread,
        isLoading: false,
        error: null,
      );
    } catch (e) {
      if (generation != _fetchGeneration) return;
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void reset() {
    _fetchGeneration++;
    _pollTimer?.cancel();
    _messageChannel?.unsubscribe();
    _messageChannel = null;
    state = const ChatState();
  }
}
