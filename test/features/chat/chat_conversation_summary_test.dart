import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/features/chat/data/models/chat_message.dart';

void main() {
  group('ChatMessage local delivery state', () {
    test('parses and clears the pending outbox state after acknowledgement', () {
      final pending = ChatMessage.fromJson({
        'id': 'message-1',
        'product_id': 'product-1',
        'buyer_id': 'buyer-1',
        'seller_id': 'seller-1',
        'sender_id': 'buyer-1',
        'receiver_id': 'seller-1',
        'message': 'Hello',
        'type': 'text',
        'is_read': false,
        'isMine': true,
        'created_at': '2026-12-25T04:30:00.000Z',
        'sync_state': 'pending',
      });

      expect(pending.isPending, isTrue);
      expect(pending.copyWith(isPending: false).isPending, isFalse);

      final failed = ChatMessage.fromJson({
        'id': 'message-2',
        'sender_id': 'buyer-1',
        'receiver_id': 'seller-1',
        'message': 'Please retry',
        'created_at': '2026-12-25T04:30:00.000Z',
        'sync_state': 'failed',
      });
      expect(failed.isFailed, isTrue);
    });
  });

  group('ChatConversationSummary.fromJson', () {
    test('hydrates a participant-scoped inbox delta snapshot', () {
      final summary = ChatConversationSummary.fromJson({
        'conversation_id': 'product-1:buyer-1',
        'product_id': 'product-1',
        'product': {
          'id': 'product-1',
          'name': 'Habesha Kemis',
          'thumbnail_url': 'https://example.test/kemis.jpg',
        },
        'buyer_id': 'buyer-1',
        'seller_id': 'seller-1',
        'is_current_user_seller': true,
        'seller_name': 'Seller',
        'buyer_name': 'Buyer',
        'unread_count': 3,
        'last_message': {
          'id': 'message-9',
          'message': 'Is this available?',
          'sender_id': 'buyer-1',
          'sender_name': 'Buyer',
          'created_at': '2026-12-25T04:30:00.000Z',
          'is_read': false,
        },
      });

      expect(summary.conversationId, 'product-1:buyer-1');
      expect(summary.productId, 'product-1');
      expect(summary.productName, 'Habesha Kemis');
      expect(summary.productThumbnailUrl, 'https://example.test/kemis.jpg');
      expect(summary.buyerId, 'buyer-1');
      expect(summary.sellerId, 'seller-1');
      expect(summary.isCurrentUserSeller, isTrue);
      expect(summary.unreadCount, 3);
      expect(summary.lastMessageId, 'message-9');
      expect(summary.lastMessageText, 'Is this available?');
      expect(summary.lastMessageSenderId, 'buyer-1');
      expect(summary.lastMessageSenderName, 'Buyer');
      expect(summary.lastMessageCreatedAt, DateTime.utc(2026, 12, 25, 4, 30));
      expect(summary.lastMessageRead, isFalse);
    });

    test('supports legacy conversations without a product', () {
      final summary = ChatConversationSummary.fromJson({
        'conversation_id': 'null:other-user',
        'product_id': null,
        'product': {'id': null, 'name': 'Product'},
        'buyer_id': 'other-user',
        'seller_id': 'current-user',
        'is_current_user_seller': true,
        'unread_count': 0,
        'last_message': {
          'id': 'message-legacy',
          'message': 'Hello',
          'sender_id': 'other-user',
          'created_at': '2026-12-25T04:30:00.000Z',
          'is_read': true,
        },
      });

      expect(summary.conversationId, 'null:other-user');
      expect(summary.productId, isEmpty);
      expect(summary.productName, 'Product');
      expect(summary.unreadCount, 0);
      expect(summary.lastMessageText, 'Hello');
      expect(summary.lastMessageRead, isTrue);
    });
  });
}
