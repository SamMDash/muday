class NotificationPreferencesModel {
  final bool allowPushNotifications;
  final bool pauseAll;
  final bool orderUpdates;
  final bool promotions;
  final bool restockAlerts;
  final bool securityAlerts;
  final bool messageAlerts;

  const NotificationPreferencesModel({
    required this.allowPushNotifications,
    required this.pauseAll,
    required this.orderUpdates,
    required this.promotions,
    required this.restockAlerts,
    required this.securityAlerts,
    required this.messageAlerts,
  });

  factory NotificationPreferencesModel.fromJson(Map<String, dynamic> json) {
    return NotificationPreferencesModel(
      allowPushNotifications: json['allowPushNotifications'] != false,
      pauseAll: json['pauseAll'] == true,
      orderUpdates: json['orderUpdates'] != false,
      promotions: json['promotions'] != false,
      restockAlerts: json['restockAlerts'] != false,
      securityAlerts: json['securityAlerts'] != false,
      messageAlerts: json['messageAlerts'] != false,
    );
  }

  bool allowsType(String type) {
    if (!allowPushNotifications || pauseAll) return false;
    final normalized = type.toLowerCase();
    if (RegExp(r'order|shipment|delivery|fulfillment').hasMatch(normalized)) {
      return orderUpdates;
    }
    if (RegExp(r'promotion|offer|campaign').hasMatch(normalized)) {
      return promotions;
    }
    if (RegExp(r'restock|stock').hasMatch(normalized)) return restockAlerts;
    if (RegExp(r'security|account|password').hasMatch(normalized)) {
      return securityAlerts;
    }
    if (RegExp(r'message|chat').hasMatch(normalized)) return messageAlerts;
    return true;
  }

  Map<String, dynamic> toJson() {
    return {
      'allowPushNotifications': allowPushNotifications,
      'pauseAll': pauseAll,
      'orderUpdates': orderUpdates,
      'promotions': promotions,
      'restockAlerts': restockAlerts,
      'securityAlerts': securityAlerts,
      'messageAlerts': messageAlerts,
    };
  }

  NotificationPreferencesModel copyWith({
    bool? allowPushNotifications,
    bool? pauseAll,
    bool? orderUpdates,
    bool? promotions,
    bool? restockAlerts,
    bool? securityAlerts,
    bool? messageAlerts,
  }) {
    return NotificationPreferencesModel(
      allowPushNotifications:
          allowPushNotifications ?? this.allowPushNotifications,
      pauseAll: pauseAll ?? this.pauseAll,
      orderUpdates: orderUpdates ?? this.orderUpdates,
      promotions: promotions ?? this.promotions,
      restockAlerts: restockAlerts ?? this.restockAlerts,
      securityAlerts: securityAlerts ?? this.securityAlerts,
      messageAlerts: messageAlerts ?? this.messageAlerts,
    );
  }

  static const NotificationPreferencesModel defaults =
      NotificationPreferencesModel(
        allowPushNotifications: true,
        pauseAll: false,
        orderUpdates: true,
        promotions: true,
        restockAlerts: true,
        securityAlerts: true,
        messageAlerts: true,
      );
}
