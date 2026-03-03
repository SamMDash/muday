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

  Future<List<ChatMessage>> getMessages({
    required String productId,
    required String sellerId,
    int limit = 50,
    int page = 1,
  }) async {
    final response = await _apiService.get(
      ApiConfig.getUrl('/chats/messages'),
      queryParameters: {
        'productId': productId,
        'sellerId': sellerId,
        'limit': limit,
        'page': page,
      },
    );

    final payload = response.data;
    if (payload is! Map || payload['success'] != true) {
      throw Exception('Failed to fetch messages');
    }

    final data = payload['data'];
    if (data is! List) return const [];

    return data
        .map(
          (item) => ChatMessage.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  Future<ChatMessage> sendMessage({
    required String productId,
    required String sellerId,
    required String text,
  }) async {
    final response = await _apiService.post(
      ApiConfig.getUrl('/chats/messages'),
      data: {
        'productId': productId,
        'sellerId': sellerId,
        'text': text,
      },
    );

    final payload = response.data;
    if (payload is! Map || payload['success'] != true) {
      throw Exception('Failed to send message');
    }

    return ChatMessage.fromJson(Map<String, dynamic>.from(payload['data']));
  }

  Future<void> markMessagesRead({
    required String productId,
    required String sellerId,
  }) async {
    await _apiService.patch(
      ApiConfig.getUrl('/chats/messages/read'),
      data: {
        'productId': productId,
        'sellerId': sellerId,
      },
    );
  }
}
