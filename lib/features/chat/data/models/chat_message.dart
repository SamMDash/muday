class ChatMessage {
  final String id;
  final String productId;
  final String buyerId;
  final String sellerId;
  final String senderId;
  final String receiverId;
  final String? senderName;
  final String? senderPhotoUrl;
  final String text;
  final String type; // 'text' | 'product_reference'
  final ProductSnapshot? productSnapshot;
  final bool isRead;
  final bool isMine;
  final DateTime createdAt;
  final DateTime? readAt;
  final bool isPending;
  final bool isFailed;

  const ChatMessage({
    required this.id,
    required this.productId,
    this.productSnapshot,
    required this.buyerId,
    required this.sellerId,
    required this.senderId,
    required this.receiverId,
    this.senderName,
    this.senderPhotoUrl,
    required this.text,
    this.type = 'text',
    required this.isRead,
    required this.isMine,
    required this.createdAt,
    this.readAt,
    this.isPending = false,
    this.isFailed = false,
  });

  ChatMessage copyWith({
    bool? isRead,
    DateTime? readAt,
    bool? isPending,
    bool? isFailed,
  }) {
    return ChatMessage(
      id: id,
      productId: productId,
      productSnapshot: productSnapshot,
      buyerId: buyerId,
      sellerId: sellerId,
      senderId: senderId,
      receiverId: receiverId,
      senderName: senderName,
      senderPhotoUrl: senderPhotoUrl,
      text: text,
      type: type,
      isRead: isRead ?? this.isRead,
      isMine: isMine,
      createdAt: createdAt,
      readAt: readAt ?? this.readAt,
      isPending: isPending ?? this.isPending,
      isFailed: isFailed ?? this.isFailed,
    );
  }

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id']?.toString() ?? '',
      productId: (json['productId'] ?? json['product_id'])?.toString() ?? '',
      productSnapshot:
          (json['productSnapshot'] ?? json['product_snapshot']) != null
              ? ProductSnapshot.fromJson(
                Map<String, dynamic>.from(
                  (json['productSnapshot'] ?? json['product_snapshot']) as Map,
                ),
              )
              : null,
      buyerId: (json['buyerId'] ?? json['buyer_id'])?.toString() ?? '',
      sellerId: (json['sellerId'] ?? json['seller_id'])?.toString() ?? '',
      senderId: (json['senderId'] ?? json['sender_id'])?.toString() ?? '',
      receiverId: (json['receiverId'] ?? json['receiver_id'])?.toString() ?? '',
      senderName: (json['senderName'] ?? json['sender_name'])?.toString(),
      senderPhotoUrl:
          (json['senderPhotoUrl'] ?? json['sender_photo_url'])?.toString(),
      text: json['message']?.toString() ?? json['text']?.toString() ?? '',
      type: json['type']?.toString() ?? 'text',
      isRead: (json['isRead'] ?? json['is_read']) == true,
      isMine: json['isMine'] == true,
      createdAt:
          DateTime.tryParse(
            (json['createdAt'] ?? json['created_at'])?.toString() ?? '',
          ) ??
          DateTime.now(),
      readAt: DateTime.tryParse(
        (json['readAt'] ?? json['read_at'])?.toString() ?? '',
      ),
      isPending: json.containsKey('sync_state')
          ? json['sync_state']?.toString() == 'pending'
          : json['is_pending'] == true,
      isFailed: json['is_failed'] == true ||
          json['sync_state']?.toString() == 'failed',
    );
  }
}

class ProductSnapshot {
  final String id;
  final String name;
  final String? imageUrl;
  final double price;
  final double? originalPrice;
  final String currency;
  final String? category;
  final String? description;

  const ProductSnapshot({
    required this.id,
    required this.name,
    this.imageUrl,
    required this.price,
    this.originalPrice,
    this.currency = 'ETB',
    this.category,
    this.description,
  });

  factory ProductSnapshot.fromJson(Map<String, dynamic> json) {
    return ProductSnapshot(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      imageUrl: (json['imageUrl'] ?? json['image_url'])?.toString(),
      price: double.tryParse((json['price'])?.toString() ?? '0') ?? 0,
      originalPrice: double.tryParse(
        (json['originalPrice'] ?? json['original_price'])?.toString() ?? '',
      ),
      currency:
          (json['currency']?.toString().trim().isNotEmpty ?? false)
              ? json['currency'].toString()
              : 'ETB',
      category: (json['category'] ?? json['subcategory'])?.toString(),
      description: json['description']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'imageUrl': imageUrl,
      'price': price,
      if (originalPrice != null) 'originalPrice': originalPrice,
      'currency': currency,
      if (category != null && category!.isNotEmpty) 'category': category,
      if (description != null && description!.isNotEmpty)
        'description': description,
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
    final rawLastMessage = json['lastMessage'] ?? json['last_message'];
    final lastMessage =
        rawLastMessage is Map
            ? Map<String, dynamic>.from(rawLastMessage)
            : const <String, dynamic>{};
    final productId = (product['id'] ?? json['product_id'])?.toString() ?? '';
    final buyerId =
        (participants['buyerId'] ?? json['buyer_id'])?.toString() ?? '';
    final sellerId =
        (participants['sellerId'] ?? json['seller_id'])?.toString() ?? '';

    return ChatConversationSummary(
      conversationId:
          (json['conversationId'] ?? json['conversation_id'])?.toString() ??
          '$productId:$buyerId:$sellerId',
      productId: productId,
      productName: product['name']?.toString() ?? 'Product',
      productThumbnailUrl:
          (product['thumbnailUrl'] ?? product['thumbnail_url'])?.toString(),
      buyerId: buyerId,
      sellerId: sellerId,
      isCurrentUserSeller:
          (participants['isCurrentUserSeller'] ??
              json['is_current_user_seller']) ==
          true,
      sellerName: (seller['name'] ?? json['seller_name'])?.toString(),
      buyerName: (buyer['name'] ?? json['buyer_name'])?.toString(),
      unreadCount:
          int.tryParse('${json['unreadCount'] ?? json['unread_count'] ?? 0}') ??
          0,
      lastMessageId: (lastMessage['id'])?.toString(),
      lastMessageText:
          (lastMessage['text'] ?? lastMessage['message'])?.toString(),
      lastMessageSenderId:
          (lastMessage['senderId'] ?? lastMessage['sender_id'])?.toString(),
      lastMessageSenderName:
          (lastMessage['senderName'] ?? lastMessage['sender_name'])?.toString(),
      lastMessageCreatedAt: DateTime.tryParse(
        (lastMessage['createdAt'] ?? lastMessage['created_at'])?.toString() ??
            '',
      ),
      lastMessageRead:
          (lastMessage['isRead'] ?? lastMessage['is_read']) == true,
    );
  }
}
