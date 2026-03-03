class ChatMessage {
  final String id;
  final String productId;
  final String buyerId;
  final String sellerId;
  final String senderId;
  final String? senderName;
  final String? senderPhotoUrl;
  final String text;
  final bool isRead;
  final bool isMine;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.productId,
    required this.buyerId,
    required this.sellerId,
    required this.senderId,
    this.senderName,
    this.senderPhotoUrl,
    required this.text,
    required this.isRead,
    required this.isMine,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id']?.toString() ?? '',
      productId: json['productId']?.toString() ?? '',
      buyerId: json['buyerId']?.toString() ?? '',
      sellerId: json['sellerId']?.toString() ?? '',
      senderId: json['senderId']?.toString() ?? '',
      senderName: json['senderName']?.toString(),
      senderPhotoUrl: json['senderPhotoUrl']?.toString(),
      text: json['text']?.toString() ?? '',
      isRead: json['isRead'] == true,
      isMine: json['isMine'] == true,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
