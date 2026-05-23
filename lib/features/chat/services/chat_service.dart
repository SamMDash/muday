import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/features/chat/data/models/chat_message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final chatServiceProvider = Provider<ChatService>((ref) {
  return ChatService(Supabase.instance.client);
});

class ChatService {
  final SupabaseClient _client;

  ChatService(this._client);

  Future<List<ChatConversationSummary>> getConversations({
    int limit = 20,
    int page = 1,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return const [];

    // This is a complex query that might need a custom RPC or a View in Supabase
    // For now, we'll try to fetch messages and group them manually or use a simplified approach
    // In a real app, you'd probably have a 'conversations' view
    try {
      final response = await _client.rpc(
        'get_user_conversations',
        params: {'user_id': user.id},
      );

      final List<dynamic> data = response;
      return data
          .map(
            (item) => ChatConversationSummary.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList();
    } catch (e) {
      // If RPC doesn't exist yet, return empty
      return const [];
    }
  }

  Future<List<ChatMessage>> getMessages({
    required String productId,
    String? sellerId,
    String? buyerId,
    int limit = 50,
    int page = 1,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return const [];

    final bId = buyerId ?? (user.id); // Default to current user if not provided
    final sId = sellerId;

    var query = _client
        .from('chat_messages')
        .select()
        .eq('product_id', productId);

    if (sId != null) {
      query = query.or('sender_id.eq.$bId,receiver_id.eq.$bId');
      query = query.or('sender_id.eq.$sId,receiver_id.eq.$sId');
    }

    final from = (page - 1) * limit;
    final to = from + limit - 1;

    final response = await query
        .order('created_at', ascending: false)
        .range(from, to);

    final List<dynamic> data = response;
    return data
        .map((item) {
          final msg = Map<String, dynamic>.from(item);
          msg['isMine'] = msg['sender_id'] == user.id;
          return ChatMessage.fromJson(msg);
        })
        .toList()
        .reversed
        .toList();
  }

  Future<ChatMessage> sendMessage({
    required String productId,
    String? text,
    String? receiverId,
    String? sellerId,
    String? buyerId,
    String type = 'text',
    ProductSnapshot? productSnapshot,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    final rId = receiverId ?? sellerId ?? buyerId;
    if (rId == null) throw Exception('Receiver ID required');

    final data = {
      'product_id': productId,
      'sender_id': user.id,
      'receiver_id': rId,
      'message': text ?? '',
      'type': type,
      if (productSnapshot != null) 'product_snapshot': productSnapshot.toJson(),
    };

    final response =
        await _client.from('chat_messages').insert(data).select().single();
    final msg = Map<String, dynamic>.from(response);
    msg['isMine'] = true;

    return ChatMessage.fromJson(msg);
  }

  Stream<List<ChatMessage>> subscribeToMessages(
    String productId, {
    String? sellerId,
    String? buyerId,
  }) {
    final user = _client.auth.currentUser;
    if (user == null) return Stream.value([]);

    return _client
        .from('chat_messages')
        .stream(primaryKey: ['id'])
        .eq('product_id', productId)
        .order('created_at')
        .map((data) {
          return data.map((item) {
            final msg = Map<String, dynamic>.from(item);
            msg['isMine'] = msg['sender_id'] == user.id;
            return ChatMessage.fromJson(msg);
          }).toList();
        });
  }

  Future<void> markMessagesRead({
    required String productId,
    String? sellerId,
    String? buyerId,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return;

    final otherUserId = sellerId ?? buyerId;
    if (otherUserId == null) return;

    await _client
        .from('chat_messages')
        .update({'is_read': true})
        .eq('product_id', productId)
        .eq('sender_id', otherUserId)
        .eq('receiver_id', user.id);
  }

  Future<ChatConversationSummary?> getConversationSummary({
    required String productId,
    String? sellerId,
    String? buyerId,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    try {
      final response = await _client.rpc(
        'get_conversation_summary',
        params: {
          'p_id': productId,
          'u_id': user.id,
          'other_u_id': sellerId ?? buyerId,
        },
      );
      return ChatConversationSummary.fromJson(
        Map<String, dynamic>.from(response),
      );
    } catch (e) {
      return null;
    }
  }
}
