import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:zemen/core/sync/connectivity_handler.dart';
import 'package:zemen/core/sync/local_outbox_processor.dart';
import 'package:zemen/features/chat/data/models/chat_message.dart';
import 'package:zemen/core/database/local_entity_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final chatServiceProvider = Provider<ChatService>((ref) {
  return ChatService(Supabase.instance.client);
});

class ChatService {
  static final LocalEntityStore _localStore = LocalEntityStore();
  final SupabaseClient _client;

  ChatService(this._client);

  RealtimeChannel subscribeToMessageChanges({
    required void Function() onChange,
  }) {
    return _client
        .channel('chat-message-badge')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'chat_messages',
          callback: (_) => onChange(),
        )
        .subscribe();
  }

  /// Listens only to rows for the active product. The screen performs its
  /// exact buyer/seller-pair query after an event so unrelated conversations
  /// for the same product are never merged into the visible thread.
  /// Keeps inbox previews and conversation unread badges synchronized.
  RealtimeChannel subscribeToInboxChanges({
    required String userId,
    required void Function() onChange,
  }) {
    return _client
        .channel('chat-inbox-$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'chat_messages',
          callback: (_) => onChange(),
        )
        .subscribe();
  }

  RealtimeChannel subscribeToConversationChanges({
    required String? productId,
    required void Function() onChange,
  }) {
    var channel = _client.channel(
      'chat-conversation-${productId ?? 'legacy-null'}',
    );
    channel = channel.onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'chat_messages',
      filter: productId == null
          ? null
          : PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'product_id',
              value: productId,
            ),
      callback: (_) => onChange(),
    );
    return channel.subscribe();
  }

  Future<void> disposeConversationChannel(RealtimeChannel channel) async {
    await _client.removeChannel(channel);
  }

  /// Counts every unread message addressed to the signed-in user.
  /// This is deliberately independent of the inbox pagination limit.
  Future<int> getUnreadCount() async {
    final user = _client.auth.currentUser;
    if (user == null || _client.auth.currentSession == null) return 0;

    try {
      final response = await _client
          .from('chat_messages')
          .select('id')
          .eq('receiver_id', user.id)
          .or('is_read.eq.false,is_read.is.null')
          .count(CountOption.exact);

      if (_client.auth.currentUser?.id != user.id) return 0;
      final count = response.count ?? 0;
      await _localStore.replaceSnapshot(
        entityType: 'chat_unread_count',
        records: {
          'total': {'count': count},
        },
        expectedUserId: user.id,
      );
      return count;
    } catch (_) {
      // Keep this as a separate cache: the inbox is paginated, while unread
      // counts must include every conversation in the account.
      if (_client.auth.currentUser?.id != user.id ||
          _client.auth.currentSession == null) {
        return 0;
      }
      try {
        final rows = await _localStore.getAll(
          'chat_unread_count',
          expectedUserId: user.id,
        );
        if (_client.auth.currentUser?.id != user.id || rows.isEmpty) return 0;
        return int.tryParse('${rows.first.payload['count'] ?? 0}') ?? 0;
      } catch (_) {
        return 0;
      }
    }
  }

  /// Returns the last committed inbox snapshot without waiting for the network.
  /// The store is keyed by the authenticated owner, so cached conversations
  /// from another account can never be displayed.
  /// Emits inbox snapshots whenever a remote fetch or durable delta page
  /// commits conversation rows to the authenticated account's SQLite store.
  Stream<List<ChatConversationSummary>> watchCachedConversations() {
    return _localStore.watch('chat_conversation').map((rows) {
      final conversations = rows
          .map((row) => ChatConversationSummary.fromJson(row.payload))
          .toList()
        ..sort(
          (a, b) => (b.lastMessageCreatedAt ?? DateTime(0)).compareTo(
            a.lastMessageCreatedAt ?? DateTime(0),
          ),
        );
      return conversations;
    });
  }

  /// Emits messages committed to the account-owned delta cache, including
  /// pending local sends and later outbox acknowledgements.
  Stream<List<ChatMessage>> watchCachedMessages({
    required String? productId,
    String? sellerId,
    String? buyerId,
  }) {
    final user = _client.auth.currentUser;
    if (user == null || _client.auth.currentSession == null) {
      return Stream.value(const []);
    }
    bool belongs(Map<String, dynamic> payload) {
      if (payload['product_id']?.toString() != productId) return false;
      final sender = payload['sender_id']?.toString();
      final receiver = payload['receiver_id']?.toString();
      if (sellerId != null && buyerId != null) {
        return (sender == buyerId && receiver == sellerId) ||
            (sender == sellerId && receiver == buyerId);
      }
      return sender == user.id || receiver == user.id;
    }

    return _localStore.watch('chat_message').map((rows) {
      final messages = rows
          .where((row) => belongs(row.payload))
          .map((row) => ChatMessage.fromJson({
                ...row.payload,
                'isMine': row.payload['sender_id'] == user.id,
                'sync_state': row.syncState,
              }))
          .toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return messages;
    });
  }

  /// Watches the separately materialized total unread count. Delta updates
  /// therefore refresh the badge even when Realtime is unavailable.
  Stream<int> watchCachedUnreadCount() {
    return _localStore.watch('chat_unread_count').map((rows) {
      if (rows.isEmpty) return 0;
      return int.tryParse('${rows.first.payload['count'] ?? 0}') ?? 0;
    });
  }

  Future<List<ChatConversationSummary>> getCachedConversations({
    int limit = 20,
    int page = 1,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null || _client.auth.currentSession == null) {
      return const [];
    }
    try {
      final rows = await _localStore.getAll(
        'chat_conversation',
        expectedUserId: user.id,
      );
      if (_client.auth.currentUser?.id != user.id ||
          _client.auth.currentSession == null) {
        return const [];
      }
      final cached = rows
          .map((row) => ChatConversationSummary.fromJson(row.payload))
          .toList()
        ..sort(
          (a, b) => (b.lastMessageCreatedAt ?? DateTime(0)).compareTo(
            a.lastMessageCreatedAt ?? DateTime(0),
          ),
        );
      final start = (page - 1) * limit;
      if (start >= cached.length) return const [];
      return cached.skip(start).take(limit).toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  Future<List<ChatConversationSummary>> getConversations({
    int limit = 20,
    int page = 1,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return const [];

    try {
      final from = (page - 1) * limit;
      final to = from + limit - 1;
      final response = await _client
          .from('chat_messages')
          .select()
          .or('sender_id.eq.${user.id},receiver_id.eq.${user.id}')
          .order('created_at', ascending: false)
          .range(from, to);

      if (_client.auth.currentUser?.id != user.id) return const [];
      final messages =
          (response as List)
              .map((item) => Map<String, dynamic>.from(item as Map))
              .toList();
      if (messages.isEmpty) {
        if (page == 1) {
          await _localStore.replaceSnapshot(
            entityType: 'chat_conversation',
            records: const {},
            expectedUserId: user.id,
          );
        }
        return const [];
      }

      // Fetch all unread rows separately so a conversation's badge is not
      // limited to the latest page of messages.
      final unreadRows = await _client
          .from('chat_messages')
          .select('product_id,sender_id')
          .eq('receiver_id', user.id)
          .or('is_read.eq.false,is_read.is.null');
      final unreadCountsByConversation = <String, int>{};
      for (final row in unreadRows) {
        final key = '${row['product_id']}:${row['sender_id']}';
        unreadCountsByConversation.update(
          key,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
      }

      final productIds =
          messages
              .map((m) => m['product_id'])
              .whereType<String>()
              .where((id) => id.trim().isNotEmpty)
              .toSet();
      final otherUserIds =
          messages
              .map(
                (m) =>
                    m['sender_id'] == user.id
                        ? m['receiver_id']
                        : m['sender_id'],
              )
              .whereType<String>()
              .toSet();
      final List<dynamic> products =
          productIds.isEmpty
              ? const []
              : await _client
                  .from('products')
                  .select('id,name,thumbnail_url')
                  .inFilter('id', productIds.toList());
      final List<dynamic> profiles =
          otherUserIds.isEmpty
              ? const []
              : await _client
                  .from('public_profiles')
                  .select('id,name,display_name,role')
                  .inFilter('id', otherUserIds.toList());

      final productsById = <String, Map<String, dynamic>>{
        for (final product in products)
          '${product['id']}': Map<String, dynamic>.from(product),
      };
      final profilesById = <String, Map<String, dynamic>>{
        for (final profile in profiles)
          '${profile['id']}': Map<String, dynamic>.from(profile),
      };
      final grouped = <String, List<Map<String, dynamic>>>{};
      for (final message in messages) {
        final otherId =
            message['sender_id'] == user.id
                ? message['receiver_id']
                : message['sender_id'];
        grouped['${message['product_id']}:$otherId'] ??= [];
        grouped['${message['product_id']}:$otherId']!.add(message);
      }

      final summaries =
          grouped.entries.map((entry) {
            final latest = entry.value.first;
            final productId = '${latest['product_id']}';
            final otherId =
                latest['sender_id'] == user.id
                    ? '${latest['receiver_id']}'
                    : '${latest['sender_id']}';
            final profile = profilesById[otherId] ?? const <String, dynamic>{};
            final otherIsSeller =
                profile['role']?.toString().toLowerCase() == 'seller';
            final product =
                productsById[productId] ?? const <String, dynamic>{};
            final unread = unreadCountsByConversation[entry.key] ?? 0;
            return ChatConversationSummary.fromJson({
              'conversation_id': entry.key,
              'product_id': productId,
              'product': product,
              'buyer_id': otherIsSeller ? user.id : otherId,
              'seller_id': otherIsSeller ? otherId : user.id,
              'seller_name':
                  otherIsSeller
                      ? (profile['display_name'] ?? profile['name'])
                      : null,
              'buyer_name':
                  otherIsSeller
                      ? null
                      : (profile['display_name'] ?? profile['name']),
              'unread_count': unread,
              'last_message': latest,
              'is_current_user_seller': !otherIsSeller,
            });
          }).toList();

      summaries.sort(
        (a, b) => (b.lastMessageCreatedAt ?? DateTime(0)).compareTo(
          a.lastMessageCreatedAt ?? DateTime(0),
        ),
      );
      final records = <String, Map<String, dynamic>>{
        for (final summary in summaries)
          summary.conversationId: _conversationToLocalJson(summary),
      };
      if (page == 1) {
        // Page one is the current inbox snapshot; remove conversations that
        // disappeared remotely instead of retaining stale cached entries.
        await _localStore.replaceSnapshot(
          entityType: 'chat_conversation',
          records: records,
          expectedUserId: user.id,
        );
      } else if (records.isNotEmpty) {
        await _localStore.upsertRecords(
          entityType: 'chat_conversation',
          records: records,
          expectedUserId: user.id,
        );
      }
      if (_client.auth.currentUser?.id != user.id) return const [];
      return summaries;
    } catch (_) {
      try {
        final rows = await _localStore.getAll(
          'chat_conversation',
          expectedUserId: user.id,
        );
        final cached = rows
            .map((row) => ChatConversationSummary.fromJson(row.payload))
            .toList()
          ..sort(
            (a, b) => (b.lastMessageCreatedAt ?? DateTime(0)).compareTo(
              a.lastMessageCreatedAt ?? DateTime(0),
            ),
          );
        final start = (page - 1) * limit;
        if (start >= cached.length) return const [];
        return cached.skip(start).take(limit).toList(growable: false);
      } catch (_) {
        return const [];
      }
    }
  }

  Future<List<ChatMessage>> getMessages({
    required String? productId,
    String? sellerId,
    String? buyerId,
    int limit = 50,
    int page = 1,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return const [];

    final bId = buyerId;
    final sId = sellerId;

    var query = _client.from('chat_messages').select();
    query =
        productId == null
            ? query.isFilter('product_id', null)
            : query.eq('product_id', productId);

    // A conversation is the exact buyer/seller pair for one product.
    // Filtering only by product (or by each participant independently)
    // can mix messages from other conversations about the same listing.
    if (bId != null && sId != null) {
      query = query.or(
        'and(sender_id.eq.$bId,receiver_id.eq.$sId),'
        'and(sender_id.eq.$sId,receiver_id.eq.$bId)',
      );
    } else {
      // Defensive fallback for legacy callers: never load messages that do
      // not involve the authenticated user.
      query = query.or('sender_id.eq.${user.id},receiver_id.eq.${user.id}');
    }

    final from = (page - 1) * limit;
    final to = from + limit - 1;
    final entityType =
        'chat_message:${productId ?? 'legacy-null'}:${bId ?? user.id}:${sId ?? user.id}';

    bool belongsToConversation(Map<String, dynamic> payload) {
      if (payload['product_id']?.toString() != productId) return false;
      final sender = payload['sender_id']?.toString();
      final receiver = payload['receiver_id']?.toString();
      if (bId != null && sId != null) {
        return (sender == bId && receiver == sId) ||
            (sender == sId && receiver == bId);
      }
      return sender == user.id || receiver == user.id;
    }

    try {
      final response = await query
          .order('created_at', ascending: false)
          .range(from, to);

      if (_client.auth.currentUser?.id != user.id) return const [];
      final List<dynamic> data = response;
      final messages = data.map((item) {
        final msg = Map<String, dynamic>.from(item);
        msg['isMine'] = msg['sender_id'] == user.id;
        return ChatMessage.fromJson(msg);
      }).toList().reversed.toList();

      final records = <String, Map<String, dynamic>>{
        for (final message in messages)
          if (message.id.isNotEmpty)
            message.id: _messageToLocalJson(message),
      };
      if (records.isNotEmpty) {
        await _localStore.upsertRecords(
          entityType: entityType,
          records: records,
          expectedUserId: user.id,
        );
      }

      // A message can have reached the server even if its response was lost.
      // Merge pending or permanently failed local sends that are absent from this page;
      // the server row wins when both copies share the same id.
      if (page == 1) {
        final pendingRows = await _localStore.getAll(
          'chat_message',
          expectedUserId: user.id,
        );
        final byId = <String, ChatMessage>{
          for (final message in messages) message.id: message,
        };
        for (final row in pendingRows) {
          if ((row.syncState != 'pending' && row.syncState != 'failed') ||
              byId.containsKey(row.entityId) ||
              !belongsToConversation(row.payload)) {
            continue;
          }
          byId[row.entityId] = ChatMessage.fromJson({
            ...row.payload,
            'isMine': row.payload['sender_id'] == user.id,
            'sync_state': row.syncState,
          });
        }
        final merged = byId.values.toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
        return merged;
      }
      return messages;
    } catch (_) {
      // A network failure does not erase the last committed conversation view.
      try {
        // Merge the conversation page cache with the durable participant-scoped
        // delta feed. The feed covers messages received while this device was
        // offline or missed realtime delivery.
        final cachedRows = await _localStore.getAll(
          entityType,
          expectedUserId: user.id,
        );
        final deltaRows = await _localStore.getAll(
          'chat_message',
          expectedUserId: user.id,
        );
        final byId = <String, Map<String, dynamic>>{};

        bool belongsToConversation(Map<String, dynamic> payload) {
          if (payload['product_id']?.toString() != productId) return false;
          final sender = payload['sender_id']?.toString();
          final receiver = payload['receiver_id']?.toString();
          if (bId != null && sId != null) {
            return (sender == bId && receiver == sId) ||
                (sender == sId && receiver == bId);
          }
          return sender == user.id || receiver == user.id;
        }

        for (final row in cachedRows) {
          byId[row.entityId] = row.payload;
        }
        for (final row in deltaRows) {
          if (belongsToConversation(row.payload)) {
            byId[row.entityId] = {
              ...row.payload,
              'sync_state': row.syncState,
            };
          }
        }

        final cached = byId.values
            .map((payload) => ChatMessage.fromJson({
                  ...payload,
                  'isMine': payload['sender_id'] == user.id,
                }))
            .toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
        final start = (page - 1) * limit;
        if (start >= cached.length) return const [];
        return cached.skip(start).take(limit).toList(growable: false);
      } catch (_) {
        return const [];
      }
    }
  }

  Map<String, dynamic> _conversationToLocalJson(
    ChatConversationSummary summary,
  ) =>
      {
        'conversation_id': summary.conversationId,
        'product_id': summary.productId,
        'product': {
          'id': summary.productId,
          'name': summary.productName,
          'thumbnail_url': summary.productThumbnailUrl,
        },
        'buyer_id': summary.buyerId,
        'seller_id': summary.sellerId,
        'is_current_user_seller': summary.isCurrentUserSeller,
        'seller_name': summary.sellerName,
        'buyer_name': summary.buyerName,
        'unread_count': summary.unreadCount,
        'last_message': {
          'id': summary.lastMessageId,
          'message': summary.lastMessageText,
          'sender_id': summary.lastMessageSenderId,
          'sender_name': summary.lastMessageSenderName,
          'created_at': summary.lastMessageCreatedAt?.toIso8601String(),
          'is_read': summary.lastMessageRead,
        },
      };

  Future<void> _upsertLocalConversationForMessage({
    required String ownerId,
    required String? productId,
    required String buyerId,
    required String sellerId,
    required ChatMessage message,
    ProductSnapshot? productSnapshot,
  }) async {
    final otherId = message.receiverId;
    final conversationId = '${productId ?? 'null'}:$otherId';
    final existingRow = await _localStore.getById(
      'chat_conversation',
      conversationId,
      expectedUserId: ownerId,
    );
    if (_client.auth.currentUser?.id != ownerId ||
        _client.auth.currentSession == null) {
      return;
    }
    final existing = existingRow == null
        ? null
        : ChatConversationSummary.fromJson(existingRow.payload);
    final summary = ChatConversationSummary(
      conversationId: conversationId,
      productId: productId ?? '',
      productName: productSnapshot?.name ?? existing?.productName ?? 'Product',
      productThumbnailUrl:
          productSnapshot?.imageUrl ?? existing?.productThumbnailUrl,
      buyerId: buyerId,
      sellerId: sellerId,
      isCurrentUserSeller: ownerId == sellerId,
      sellerName: existing?.sellerName,
      buyerName: existing?.buyerName,
      unreadCount: existing?.unreadCount ?? 0,
      lastMessageId: message.id,
      lastMessageText: message.text,
      lastMessageSenderId: ownerId,
      lastMessageSenderName: existing?.lastMessageSenderName,
      lastMessageCreatedAt: message.createdAt,
      lastMessageRead: false,
    );
    await _localStore.upsertRecords(
      entityType: 'chat_conversation',
      records: {conversationId: _conversationToLocalJson(summary)},
      expectedUserId: ownerId,
    );
  }

  Map<String, dynamic> _messageToLocalJson(ChatMessage message) => {
        'id': message.id,
        'product_id': message.productId,
        'buyer_id': message.buyerId,
        'seller_id': message.sellerId,
        'sender_id': message.senderId,
        'receiver_id': message.receiverId,
        'sender_name': message.senderName,
        'sender_photo_url': message.senderPhotoUrl,
        'message': message.text,
        'type': message.type,
        'product_snapshot': message.productSnapshot?.toJson(),
        'is_read': message.isRead,
        'isMine': message.isMine,
        'created_at': message.createdAt.toIso8601String(),
        'read_at': message.readAt?.toIso8601String(),
      };

  Future<ChatMessage> sendMessage({
    required String? productId,
    String? text,
    String? receiverId,
    String? sellerId,
    String? buyerId,
    String type = 'text',
    ProductSnapshot? productSnapshot,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null || _client.auth.currentSession == null) {
      throw StateError('Not authenticated');
    }

    if (sellerId != null &&
        buyerId != null &&
        sellerId != user.id &&
        buyerId != user.id) {
      throw StateError('The signed-in account is not a conversation participant.');
    }
    final String? inferredReceiver;
    if (sellerId == user.id) {
      inferredReceiver = buyerId;
    } else if (buyerId == user.id) {
      inferredReceiver = sellerId;
    } else {
      inferredReceiver = sellerId ?? buyerId;
    }
    final rId = receiverId ?? inferredReceiver;
    final uuidPattern = RegExp(
      r'[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}',
      caseSensitive: false,
    );
    if (rId == null ||
        rId == user.id ||
        rId.length != 36 ||
        !uuidPattern.hasMatch(rId)) {
      throw StateError('A valid receiver ID is required');
    }
    final messageText = text ?? '';
    final isProductReference = type == 'product_reference';
    if (type != 'text' && !isProductReference) {
      throw StateError('Unsupported message type.');
    }
    if ((!isProductReference && messageText.trim().isEmpty) ||
        messageText.length > 4000) {
      throw StateError('Enter a message between 1 and 4000 characters.');
    }
    if (productId != null &&
        !RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}

    final messageId = const Uuid().v4();
    final createdAt = DateTime.now().toUtc().toIso8601String();
    final resolvedBuyerId =
        buyerId ?? (sellerId == user.id ? rId : user.id);
    final resolvedSellerId =
        sellerId ?? (buyerId == user.id ? rId : user.id);
    final localPayload = <String, dynamic>{
      'id': messageId,
      'product_id': productId,
      'buyer_id': resolvedBuyerId,
      'seller_id': resolvedSellerId,
      'sender_id': user.id,
      'receiver_id': rId,
      'message': messageText,
      'type': type,
      'product_snapshot': productSnapshot?.toJson(),
      'is_read': false,
      'isMine': true,
      'created_at': createdAt,
      'is_pending': true,
    };

    Future<ChatMessage> queueForReconnect() async {
      if (type != 'text' && type != 'product_reference') {
        throw StateError('This message type requires an internet connection.');
      }
      await _localStore.save(
        entityType: 'chat_message',
        entityId: messageId,
        payload: localPayload,
        mutationType: 'chat_message_send',
        mutationId: messageId,
        expectedUserId: user.id,
      );
      final queuedMessage = ChatMessage.fromJson({
        ...localPayload,
        'sync_state': 'pending',
      });
      try {
        await _upsertLocalConversationForMessage(
          ownerId: user.id,
          productId: productId,
          buyerId: resolvedBuyerId,
          sellerId: resolvedSellerId,
          message: queuedMessage,
          productSnapshot: productSnapshot,
        );
      } catch (_) {
        // The message/outbox record remains durable even if summary hydration
        // has to wait for the server conversation delta.
      }
      return queuedMessage;
    }

    if (ConnectivityHandler.instance.isOffline) {
      return queueForReconnect();
    }

    // The client-generated UUID is also the idempotency key. If the server
    // commits the insert but the response is lost, the outbox can safely retry
    // with ON CONFLICT DO NOTHING rather than creating a duplicate message.
    final data = <String, dynamic>{
      'id': messageId,
      'product_id': productId,
      'sender_id': user.id,
      'receiver_id': rId,
      'message': messageText,
      'type': type,
      if (productSnapshot != null)
        'product_snapshot': productSnapshot.toJson(),
    };

    try {
      final response =
          await _client.from('chat_messages').insert(data).select().single();
      if (_client.auth.currentUser?.id != user.id ||
          _client.auth.currentSession == null) {
        throw StateError('Account changed while sending the message.');
      }
      final msg = Map<String, dynamic>.from(response);
      msg['isMine'] = true;
      final message = ChatMessage.fromJson(msg);
      try {
        await _localStore.upsertRecords(
          entityType: 'chat_message',
          records: {message.id: _messageToLocalJson(message)},
          expectedUserId: user.id,
        );
        await _upsertLocalConversationForMessage(
          ownerId: user.id,
          productId: productId,
          buyerId: resolvedBuyerId,
          sellerId: resolvedSellerId,
          message: message,
          productSnapshot: productSnapshot,
        );
      } catch (_) {
        // The server feed remains the recovery path if local cache writing
        // fails after the authoritative insert has committed.
      }
      return message;
    } catch (error) {
      if (_client.auth.currentUser?.id != user.id ||
          _client.auth.currentSession == null) {
        rethrow;
      }
      if (_isTransientChatSendError(error) && type == 'text') {
        return queueForReconnect();
      }
      rethrow;
    }
  }

  Future<void> retryMessage(String messageId) async {
    final user = _client.auth.currentUser;
    if (user == null || _client.auth.currentSession == null) {
      throw StateError('Not authenticated');
    }
    await _localStore.retryMutation(
      messageId,
      expectedUserId: user.id,
    );
    if (_client.auth.currentUser?.id != user.id ||
        _client.auth.currentSession == null) {
      return;
    }
    if (ConnectivityHandler.instance.isOnline) {
      await LocalOutboxProcessor.instance.processPending();
    }
  }

  bool _isTransientChatSendError(Object error) {
    if (error is SocketException ||
        error is TimeoutException ||
        error is HttpException ||
        error is HandshakeException) {
      return true;
    }
    final message = error.toString().toLowerCase();
    return message.contains('socket') ||
        message.contains('network') ||
        message.contains('connection') ||
        message.contains('timeout') ||
        message.contains('handshake') ||
        message.contains('host lookup') ||
        message.contains('failed to fetch') ||
        message.contains('connection refused') ||
        message.contains('connection reset') ||
        message.contains('no address associated') ||
        message.contains('xmlhttprequest') ||
        message.contains('networkerror') ||
        message.contains('network request failed');
  }

  Stream<List<ChatMessage>> subscribeToMessages(
    String? productId, {
    String? sellerId,
    String? buyerId,
  }) {
    final user = _client.auth.currentUser;
    if (user == null) return Stream.value([]);

    final query = _client.from('chat_messages').stream(primaryKey: ['id']);
    final stream = query.order('created_at');

    return stream.map((data) {
      final visibleData = data.where((item) {
        if (item['product_id']?.toString() != productId) return false;
        final senderId = item['sender_id']?.toString();
        final receiverId = item['receiver_id']?.toString();
        if (sellerId != null && buyerId != null) {
          return (senderId == buyerId && receiverId == sellerId) ||
              (senderId == sellerId && receiverId == buyerId);
        }
        return senderId == user.id || receiverId == user.id;
      });
      return visibleData.map((item) {
        final msg = Map<String, dynamic>.from(item);
        msg['isMine'] = msg['sender_id'] == user.id;
        return ChatMessage.fromJson(msg);
      }).toList();
    });
  }

  Future<List<String>> _queueCachedReadReceipts({
    required String ownerId,
    required String otherUserId,
    required String? productId,
  }) async {
    final rows = await _localStore.getAll(
      'chat_message',
      expectedUserId: ownerId,
    );
    if (_client.auth.currentUser?.id != ownerId ||
        _client.auth.currentSession == null) {
      return const [];
    }
    final readAt = DateTime.now().toUtc().toIso8601String();
    final queuedIds = <String>[];
    for (final row in rows) {
      final payload = Map<String, dynamic>.from(row.payload);
      if (payload['receiver_id']?.toString() != ownerId ||
          payload['sender_id']?.toString() != otherUserId ||
          payload['is_read'] == true ||
          payload['product_id']?.toString() != productId) {
        continue;
      }
      if (_client.auth.currentUser?.id != ownerId ||
          _client.auth.currentSession == null) {
        break;
      }
      final messageId = row.entityId;
      payload['is_read'] = true;
      payload['read_at'] = readAt;
      await _localStore.save(
        entityType: 'chat_message',
        entityId: messageId,
        payload: payload,
        mutationType: 'chat_message_read_receipt',
        mutationId: 'chat-read-$messageId',
        expectedUserId: ownerId,
      );
      queuedIds.add(messageId);
    }
    return queuedIds;
  }

  Future<void> _updateCachedReadReceipts({
    required String ownerId,
    required List<String> messageIds,
  }) async {
    if (messageIds.isEmpty) return;
    final rows = await _localStore.getAll(
      'chat_message',
      expectedUserId: ownerId,
    );
    if (_client.auth.currentUser?.id != ownerId ||
        _client.auth.currentSession == null) {
      return;
    }
    final readAt = DateTime.now().toUtc().toIso8601String();
    final records = <String, Map<String, dynamic>>{};
    for (final row in rows) {
      if (!messageIds.contains(row.entityId)) continue;
      records[row.entityId] = {
        ...row.payload,
        'is_read': true,
        'read_at': readAt,
      };
    }
    if (records.isNotEmpty) {
      await _localStore.upsertRecords(
        entityType: 'chat_message',
        records: records,
        expectedUserId: ownerId,
      );
    }
  }

  Future<List<String>> markMessagesRead({
    required String? productId,
    String? sellerId,
    String? buyerId,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null || _client.auth.currentSession == null) {
      return const [];
    }

    final otherUserId =
        sellerId == user.id
            ? buyerId
            : buyerId == user.id
            ? sellerId
            : sellerId ?? buyerId;
    if (otherUserId == null || otherUserId == user.id) return const [];

    if (ConnectivityHandler.instance.isOffline) {
      return _queueCachedReadReceipts(
        ownerId: user.id,
        otherUserId: otherUserId,
        productId: productId,
      );
    }

    try {
      var query = _client.from('chat_messages').update({
        'is_read': true,
        'read_at': DateTime.now().toUtc().toIso8601String(),
      });
      query =
          productId == null
              ? query.isFilter('product_id', null)
              : query.eq('product_id', productId);

      // Include legacy NULL read states as unread. The database policy permits
      // the recipient to update only the read-receipt fields.
      final updated = await query
          .eq('sender_id', otherUserId)
          .eq('receiver_id', user.id)
          .or('is_read.eq.false,is_read.is.null')
          .select('id');
      if (_client.auth.currentUser?.id != user.id ||
          _client.auth.currentSession == null) {
        return const [];
      }
      final messageIds =
          updated.map<String>((row) => row['id'].toString()).toList();
      await _updateCachedReadReceipts(
        ownerId: user.id,
        messageIds: messageIds,
      );
      return messageIds;
    } catch (error) {
      if (_client.auth.currentUser?.id != user.id ||
          _client.auth.currentSession == null) {
        return const [];
      }
      if (_isTransientChatSendError(error)) {
        return _queueCachedReadReceipts(
          ownerId: user.id,
          otherUserId: otherUserId,
          productId: productId,
        );
      }
      rethrow;
    }
  }

  Future<ChatConversationSummary?> getConversationSummary({
    required String? productId,
    String? sellerId,
    String? buyerId,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final messages = await getMessages(
      productId: productId,
      sellerId: sellerId,
      buyerId: buyerId,
      limit: 1,
    );
    if (messages.isEmpty) return null;
    final latest = messages.last;
    return ChatConversationSummary.fromJson({
      'conversation_id': '$productId:${sellerId ?? buyerId ?? ''}',
      'product_id': productId,
      'product': {'id': productId, 'name': 'Product'},
      'buyer_id':
          buyerId ?? (latest.senderId == user.id ? user.id : latest.senderId),
      'seller_id':
          sellerId ??
          (latest.senderId == user.id ? latest.receiverId : user.id),
      'unread_count': 0,
      'last_message': {
        'id': latest.id,
        'message': latest.text,
        'sender_id': latest.senderId,
        'created_at': latest.createdAt.toIso8601String(),
        'is_read': latest.isRead,
      },
    });
  }
}
,
          caseSensitive: false,
        ).hasMatch(productId)) {
      throw StateError('Invalid product ID.');
    }
    if (isProductReference &&
        (productSnapshot == null ||
            productId == null ||
            productSnapshot.id != productId ||
            productSnapshot.name.trim().isEmpty ||
            !productSnapshot.price.isFinite ||
            productSnapshot.price < 0)) {
      throw StateError('A valid product snapshot is required to share a product.');
    }

    final messageId = const Uuid().v4();
    final createdAt = DateTime.now().toUtc().toIso8601String();
    final resolvedBuyerId =
        buyerId ?? (sellerId == user.id ? rId : user.id);
    final resolvedSellerId =
        sellerId ?? (buyerId == user.id ? rId : user.id);
    final localPayload = <String, dynamic>{
      'id': messageId,
      'product_id': productId,
      'buyer_id': resolvedBuyerId,
      'seller_id': resolvedSellerId,
      'sender_id': user.id,
      'receiver_id': rId,
      'message': messageText,
      'type': type,
      'product_snapshot': productSnapshot?.toJson(),
      'is_read': false,
      'isMine': true,
      'created_at': createdAt,
      'is_pending': true,
    };

    Future<ChatMessage> queueForReconnect() async {
      if (type != 'text') {
        throw StateError('This message type requires an internet connection.');
      }
      await _localStore.save(
        entityType: 'chat_message',
        entityId: messageId,
        payload: localPayload,
        mutationType: 'chat_message_send',
        mutationId: messageId,
        expectedUserId: user.id,
      );
      final queuedMessage = ChatMessage.fromJson({
        ...localPayload,
        'sync_state': 'pending',
      });
      try {
        await _upsertLocalConversationForMessage(
          ownerId: user.id,
          productId: productId,
          buyerId: resolvedBuyerId,
          sellerId: resolvedSellerId,
          message: queuedMessage,
          productSnapshot: productSnapshot,
        );
      } catch (_) {
        // The message/outbox record remains durable even if summary hydration
        // has to wait for the server conversation delta.
      }
      return queuedMessage;
    }

    if (ConnectivityHandler.instance.isOffline) {
      return queueForReconnect();
    }

    // The client-generated UUID is also the idempotency key. If the server
    // commits the insert but the response is lost, the outbox can safely retry
    // with ON CONFLICT DO NOTHING rather than creating a duplicate message.
    final data = <String, dynamic>{
      'id': messageId,
      'product_id': productId,
      'sender_id': user.id,
      'receiver_id': rId,
      'message': messageText,
      'type': type,
      if (productSnapshot != null)
        'product_snapshot': productSnapshot.toJson(),
    };

    try {
      final response =
          await _client.from('chat_messages').insert(data).select().single();
      if (_client.auth.currentUser?.id != user.id ||
          _client.auth.currentSession == null) {
        throw StateError('Account changed while sending the message.');
      }
      final msg = Map<String, dynamic>.from(response);
      msg['isMine'] = true;
      final message = ChatMessage.fromJson(msg);
      try {
        await _localStore.upsertRecords(
          entityType: 'chat_message',
          records: {message.id: _messageToLocalJson(message)},
          expectedUserId: user.id,
        );
        await _upsertLocalConversationForMessage(
          ownerId: user.id,
          productId: productId,
          buyerId: resolvedBuyerId,
          sellerId: resolvedSellerId,
          message: message,
          productSnapshot: productSnapshot,
        );
      } catch (_) {
        // The server feed remains the recovery path if local cache writing
        // fails after the authoritative insert has committed.
      }
      return message;
    } catch (error) {
      if (_client.auth.currentUser?.id != user.id ||
          _client.auth.currentSession == null) {
        rethrow;
      }
      if (_isTransientChatSendError(error) && type == 'text') {
        return queueForReconnect();
      }
      rethrow;
    }
  }

  Future<void> retryMessage(String messageId) async {
    final user = _client.auth.currentUser;
    if (user == null || _client.auth.currentSession == null) {
      throw StateError('Not authenticated');
    }
    await _localStore.retryMutation(
      messageId,
      expectedUserId: user.id,
    );
    if (_client.auth.currentUser?.id != user.id ||
        _client.auth.currentSession == null) {
      return;
    }
    if (ConnectivityHandler.instance.isOnline) {
      await LocalOutboxProcessor.instance.processPending();
    }
  }

  bool _isTransientChatSendError(Object error) {
    if (error is SocketException ||
        error is TimeoutException ||
        error is HttpException ||
        error is HandshakeException) {
      return true;
    }
    final message = error.toString().toLowerCase();
    return message.contains('socket') ||
        message.contains('network') ||
        message.contains('connection') ||
        message.contains('timeout') ||
        message.contains('handshake') ||
        message.contains('host lookup') ||
        message.contains('failed to fetch') ||
        message.contains('connection refused') ||
        message.contains('connection reset') ||
        message.contains('no address associated') ||
        message.contains('xmlhttprequest') ||
        message.contains('networkerror') ||
        message.contains('network request failed');
  }

  Stream<List<ChatMessage>> subscribeToMessages(
    String? productId, {
    String? sellerId,
    String? buyerId,
  }) {
    final user = _client.auth.currentUser;
    if (user == null) return Stream.value([]);

    final query = _client.from('chat_messages').stream(primaryKey: ['id']);
    final stream = query.order('created_at');

    return stream.map((data) {
      final visibleData = data.where((item) {
        if (item['product_id']?.toString() != productId) return false;
        final senderId = item['sender_id']?.toString();
        final receiverId = item['receiver_id']?.toString();
        if (sellerId != null && buyerId != null) {
          return (senderId == buyerId && receiverId == sellerId) ||
              (senderId == sellerId && receiverId == buyerId);
        }
        return senderId == user.id || receiverId == user.id;
      });
      return visibleData.map((item) {
        final msg = Map<String, dynamic>.from(item);
        msg['isMine'] = msg['sender_id'] == user.id;
        return ChatMessage.fromJson(msg);
      }).toList();
    });
  }

  Future<List<String>> _queueCachedReadReceipts({
    required String ownerId,
    required String otherUserId,
    required String? productId,
  }) async {
    final rows = await _localStore.getAll(
      'chat_message',
      expectedUserId: ownerId,
    );
    if (_client.auth.currentUser?.id != ownerId ||
        _client.auth.currentSession == null) {
      return const [];
    }
    final readAt = DateTime.now().toUtc().toIso8601String();
    final queuedIds = <String>[];
    for (final row in rows) {
      final payload = Map<String, dynamic>.from(row.payload);
      if (payload['receiver_id']?.toString() != ownerId ||
          payload['sender_id']?.toString() != otherUserId ||
          payload['is_read'] == true ||
          payload['product_id']?.toString() != productId) {
        continue;
      }
      if (_client.auth.currentUser?.id != ownerId ||
          _client.auth.currentSession == null) {
        break;
      }
      final messageId = row.entityId;
      payload['is_read'] = true;
      payload['read_at'] = readAt;
      await _localStore.save(
        entityType: 'chat_message',
        entityId: messageId,
        payload: payload,
        mutationType: 'chat_message_read_receipt',
        mutationId: 'chat-read-$messageId',
        expectedUserId: ownerId,
      );
      queuedIds.add(messageId);
    }
    return queuedIds;
  }

  Future<void> _updateCachedReadReceipts({
    required String ownerId,
    required List<String> messageIds,
  }) async {
    if (messageIds.isEmpty) return;
    final rows = await _localStore.getAll(
      'chat_message',
      expectedUserId: ownerId,
    );
    if (_client.auth.currentUser?.id != ownerId ||
        _client.auth.currentSession == null) {
      return;
    }
    final readAt = DateTime.now().toUtc().toIso8601String();
    final records = <String, Map<String, dynamic>>{};
    for (final row in rows) {
      if (!messageIds.contains(row.entityId)) continue;
      records[row.entityId] = {
        ...row.payload,
        'is_read': true,
        'read_at': readAt,
      };
    }
    if (records.isNotEmpty) {
      await _localStore.upsertRecords(
        entityType: 'chat_message',
        records: records,
        expectedUserId: ownerId,
      );
    }
  }

  Future<List<String>> markMessagesRead({
    required String? productId,
    String? sellerId,
    String? buyerId,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null || _client.auth.currentSession == null) {
      return const [];
    }

    final otherUserId =
        sellerId == user.id
            ? buyerId
            : buyerId == user.id
            ? sellerId
            : sellerId ?? buyerId;
    if (otherUserId == null || otherUserId == user.id) return const [];

    if (ConnectivityHandler.instance.isOffline) {
      return _queueCachedReadReceipts(
        ownerId: user.id,
        otherUserId: otherUserId,
        productId: productId,
      );
    }

    var query = _client.from('chat_messages').update({
      'is_read': true,
      'read_at': DateTime.now().toUtc().toIso8601String(),
    });
    query =
        productId == null
            ? query.isFilter('product_id', null)
            : query.eq('product_id', productId);

    // Include legacy NULL read states as unread. The database policy permits
    // the recipient to update only the read-receipt fields.
    final updated = await query
        .eq('sender_id', otherUserId)
        .eq('receiver_id', user.id)
        .or('is_read.eq.false,is_read.is.null')
        .select('id');
    if (_client.auth.currentUser?.id != user.id ||
        _client.auth.currentSession == null) {
      return const [];
    }
    final messageIds =
        updated.map<String>((row) => row['id'].toString()).toList();
    await _updateCachedReadReceipts(
      ownerId: user.id,
      messageIds: messageIds,
    );
    return messageIds;
  }

  Future<ChatConversationSummary?> getConversationSummary({
    required String? productId,
    String? sellerId,
    String? buyerId,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final messages = await getMessages(
      productId: productId,
      sellerId: sellerId,
      buyerId: buyerId,
      limit: 1,
    );
    if (messages.isEmpty) return null;
    final latest = messages.last;
    return ChatConversationSummary.fromJson({
      'conversation_id': '$productId:${sellerId ?? buyerId ?? ''}',
      'product_id': productId,
      'product': {'id': productId, 'name': 'Product'},
      'buyer_id':
          buyerId ?? (latest.senderId == user.id ? user.id : latest.senderId),
      'seller_id':
          sellerId ??
          (latest.senderId == user.id ? latest.receiverId : user.id),
      'unread_count': 0,
      'last_message': {
        'id': latest.id,
        'message': latest.text,
        'sender_id': latest.senderId,
        'created_at': latest.createdAt.toIso8601String(),
        'is_read': latest.isRead,
      },
    });
  }
}
