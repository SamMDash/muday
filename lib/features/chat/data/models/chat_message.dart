class ChatMessage {
  final String id;
  final String productId;
  final String buyerId;
  final String sellerId;
  final String senderId;
  final String? senderName;
  final String? senderPhotoUrl;
  final String text;
  final String type; // 'text' | 'product_reference'
  final ProductSnapshot? productSnapshot;
  final bool isRead;
  final bool isMine;
  final DateTime createdAt;
  final DateTime? readAt;

  const ChatMessage({
    required this.id,
    required this.productId,
    this.productSnapshot,
    required this.buyerId,
    required this.sellerId,
    required this.senderId,
    this.senderName,
    this.senderPhotoUrl,
    required this.text,
    this.type = 'text',
    required this.isRead,
    required this.isMine,
    required this.createdAt,
    this.readAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id']?.toString() ?? '',
      productId: json['productId']?.toString() ?? '',
      productSnapshot: json['productSnapshot'] != null
          ? ProductSnapshot.fromJson(Map<String, dynamic>.from(json['productSnapshot'] as Map))
          : null,
      buyerId: json['buyerId']?.toString() ?? '',
      sellerId: json['sellerId']?.toString() ?? '',
      senderId: json['senderId']?.toString() ?? '',
      senderName: json['senderName']?.toString(),
      senderPhotoUrl: json['senderPhotoUrl']?.toString(),
      text: json['text']?.toString() ?? '',
      type: json['type']?.toString() ?? 'text',
      isRead: json['isRead'] == true,
      isMine: json['isMine'] == true,
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      readAt: DateTime.tryParse(json['readAt']?.toString() ?? ''),
    );
  }
}

class ProductSnapshot {
  final String id;
  final String name;
  final String? imageUrl;
  final double price;

  const ProductSnapshot({
    required this.id,
    required this.name,
    this.imageUrl,
    required this.price,
  });

  factory ProductSnapshot.fromJson(Map<String, dynamic> json) {
    return ProductSnapshot(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      imageUrl: json['imageUrl']?.toString(),
      price: double.tryParse(json['price']?.toString() ?? '0') ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'imageUrl': imageUrl,
      'price': price,
    };
  }
}

class ChatConversationSummary {
  final String conversationId;
  final String productId;
  final String productName;
  final String? productThumbnailUrl;
  final String buyerId;
  final String sellerId;
  final bool isCurrentUserSeller;
  final String? sellerName;
  final String? buyerName;
  final int unreadCount;
  final String? lastMessageId;
  final String? lastMessageText;
  final String? lastMessageSenderId;
  final String? lastMessageSenderName;
  final DateTime? lastMessageCreatedAt;
  final bool lastMessageRead;

  const ChatConversationSummary({
    required this.conversationId,
    required this.productId,
    required this.productName,
    this.productThumbnailUrl,
    required this.buyerId,
    required this.sellerId,
    required this.isCurrentUserSeller,
    this.sellerName,
    this.buyerName,
    required this.unreadCount,
    this.lastMessageId,
    this.lastMessageText,
    this.lastMessageSenderId,
    this.lastMessageSenderName,
    this.lastMessageCreatedAt,
    this.lastMessageRead = false,
  });

  factory ChatConversationSummary.fromJson(Map<String, dynamic> json) {
    final product =
        (json['product'] is Map<String, dynamic>)
            ? json['product'] as Map<String, dynamic>
            : const <String, dynamic>{};
    final participants =
        (json['participants'] is Map<String, dynamic>)
            ? json['participants'] as Map<String, dynamic>
            : const <String, dynamic>{};
    final seller =
        (json['seller'] is Map<String, dynamic>)
            ? json['seller'] as Map<String, dynamic>
            : const <String, dynamic>{};
    final buyer =
        (json['buyer'] is Map<String, dynamic>)
            ? json['buyer'] as Map<String, dynamic>
            : const <String, dynamic>{};
    final lastMessage =
        (json['lastMessage'] is Map<String, dynamic>)
            ? json['lastMessage'] as Map<String, dynamic>
            : const <String, dynamic>{};
    final productId = product['id']?.toString() ?? '';
    final buyerId = participants['buyerId']?.toString() ?? '';
    final sellerId = participants['sellerId']?.toString() ?? '';

    return ChatConversationSummary(
      conversationId:
          json['conversationId']?.toString() ?? '$productId:$buyerId:$sellerId',
      productId: productId,
      productName: product['name']?.toString() ?? 'Product',
      productThumbnailUrl: product['thumbnailUrl']?.toString(),
      buyerId: buyerId,
      sellerId: sellerId,
      isCurrentUserSeller: participants['isCurrentUserSeller'] == true,
      sellerName: seller['name']?.toString(),
      buyerName: buyer['name']?.toString(),
      unreadCount: int.tryParse('${json['unreadCount'] ?? 0}') ?? 0,
      lastMessageId: lastMessage['id']?.toString(),
      lastMessageText: lastMessage['text']?.toString(),
      lastMessageSenderId: lastMessage['senderId']?.toString(),
      lastMessageSenderName: lastMessage['senderName']?.toString(),
      lastMessageCreatedAt: DateTime.tryParse(
        lastMessage['createdAt']?.toString() ?? '',
      ),
      lastMessageRead: lastMessage['isRead'] == true,
    );
  }
}
