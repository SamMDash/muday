import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/core/services/api/api_service.dart';
import 'package:zemen/features/chat/data/models/chat_message.dart';

final chatServiceProvider = Provider<ChatService>((ref) {
  return ChatService(ref.read(apiServiceProvider));
});

class ChatService {
  final ApiService _apiService;

  ChatService(this._apiService);

  Future<List<ChatConversationSummary>> getConversations({
    int limit = 20,
    int page = 1,
  }) async {
    final response = await _apiService.get(
      ApiConfig.getUrl('/chats/conversations'),
      queryParameters: {'limit': limit, 'page': page},
    );

    final payload = response.data;
    if (payload is! Map || payload['success'] != true) {
      throw Exception('Failed to fetch chat conversations');
    }

    final data = payload['data'];
    if (data is! List) return const [];

    return data
        .map(
          (item) => ChatConversationSummary.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  Future<ChatConversationSummary> getConversationSummary({
    required String productId,
    String? sellerId,
    String? buyerId,
  }) async {
    final queryParameters = <String, dynamic>{};
    if (sellerId != null && sellerId.trim().isNotEmpty) {
      queryParameters['sellerId'] = sellerId.trim();
    }
    if (buyerId != null && buyerId.trim().isNotEmpty) {
      queryParameters['buyerId'] = buyerId.trim();
    }

    final response = await _apiService.get(
      ApiConfig.getUrl('/chats/conversations/$productId'),
      queryParameters: queryParameters,
    );

    final payload = response.data;
    if (payload is! Map || payload['success'] != true) {
      throw Exception('Failed to fetch chat details');
    }

    return ChatConversationSummary.fromJson(
      Map<String, dynamic>.from(payload['data'] as Map),
    );
  }

  Future<List<ChatMessage>> getMessages({
    required String productId,
    String? sellerId,
    String? buyerId,
    int limit = 50,
    int page = 1,
  }) async {
    final queryParameters = <String, dynamic>{
      'productId': productId,
      'limit': limit,
      'page': page,
    };
    if (sellerId != null && sellerId.trim().isNotEmpty) {
      queryParameters['sellerId'] = sellerId.trim();
    }
    if (buyerId != null && buyerId.trim().isNotEmpty) {
      queryParameters['buyerId'] = buyerId.trim();
    }

    final response = await _apiService.get(
      ApiConfig.getUrl('/chats/messages'),
      queryParameters: queryParameters,
    );

    final payload = response.data;
    if (payload is! Map || payload['success'] != true) {
      throw Exception('Failed to fetch messages');
    }

    final data = payload['data'];
    if (data is! List) return const [];

    return data
        .map((item) => ChatMessage.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<ChatMessage> sendMessage({
    required String productId,
    String? sellerId,
    String? buyerId,
    String? text,
    String type = 'text',
    ProductSnapshot? productSnapshot,
  }) async {
    final data = <String, dynamic>{
      'productId': productId,
      'type': type,
    };
    if (text != null) data['text'] = text;
    if (productSnapshot != null) {
      data['productSnapshot'] = productSnapshot.toJson();
    }
    if (sellerId != null && sellerId.trim().isNotEmpty) {
      data['sellerId'] = sellerId.trim();
    }
    if (buyerId != null && buyerId.trim().isNotEmpty) {
      data['buyerId'] = buyerId.trim();
    }

    final response = await _apiService.post(
      ApiConfig.getUrl('/chats/messages'),
      data: data,
    );

    final payload = response.data;
    if (payload is! Map || payload['success'] != true) {
      throw Exception('Failed to send message');
    }

    return ChatMessage.fromJson(Map<String, dynamic>.from(payload['data']));
  }

  Future<void> markMessagesRead({
    required String productId,
    String? sellerId,
    String? buyerId,
  }) async {
    final data = <String, dynamic>{'productId': productId};
    if (sellerId != null && sellerId.trim().isNotEmpty) {
      data['sellerId'] = sellerId.trim();
    }
    if (buyerId != null && buyerId.trim().isNotEmpty) {
      data['buyerId'] = buyerId.trim();
    }

    await _apiService.patch(
      ApiConfig.getUrl('/chats/messages/read'),
      data: data,
    );
  }
}
