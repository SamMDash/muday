class NotificationItemModel {
  final String id;
  final String title;
  final String body;
  final String type;
  final String channel;
  final String priority;
  final Map<String, dynamic> data;
  final bool isRead;
  final DateTime? readAt;
  final DateTime createdAt;

  NotificationItemModel({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.channel,
    required this.priority,
    required this.data,
    required this.isRead,
    required this.readAt,
    required this.createdAt,
  });

  factory NotificationItemModel.fromJson(Map<String, dynamic> json) {
    return NotificationItemModel(
      id: json['_id'] ?? json['id'] ?? '',
      title: json['title'] ?? '',
      body: json['body'] ?? '',
      type: json['type'] ?? 'system',
      channel: json['channel'] ?? 'in_app',
      priority: json['priority'] ?? 'normal',
      data: Map<String, dynamic>.from(json['data'] ?? {}),
      isRead: json['isRead'] == true || json['is_read'] == true,
      readAt: (json['readAt'] ?? json['read_at']) != null
          ? DateTime.tryParse((json['readAt'] ?? json['read_at']).toString())
          : null,
      createdAt:
          (json['createdAt'] ?? json['created_at']) != null
              ? DateTime.tryParse((json['createdAt'] ?? json['created_at']).toString()) ?? DateTime.now()
              : DateTime.now(),
    );
  }

  NotificationItemModel copyWith({
    String? id,
    String? title,
    String? body,
    String? type,
    String? channel,
    String? priority,
    Map<String, dynamic>? data,
    bool? isRead,
    DateTime? readAt,
    DateTime? createdAt,
  }) {
    return NotificationItemModel(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      type: type ?? this.type,
      channel: channel ?? this.channel,
      priority: priority ?? this.priority,
      data: data ?? this.data,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
