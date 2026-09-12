class NotificationPreferencesModel {
  final bool allowPushNotifications;
  final bool pauseAll;
  final bool orderUpdates;
  final bool promotions;
  final bool restockAlerts;
  final bool securityAlerts;

  const NotificationPreferencesModel({
    required this.allowPushNotifications,
    required this.pauseAll,
    required this.orderUpdates,
    required this.promotions,
    required this.restockAlerts,
    required this.securityAlerts,
  });

  factory NotificationPreferencesModel.fromJson(Map<String, dynamic> json) {
    return NotificationPreferencesModel(
      allowPushNotifications: json['allowPushNotifications'] == true,
      pauseAll: json['pauseAll'] == true,
      orderUpdates: json['orderUpdates'] != false,
      promotions: json['promotions'] != false,
      restockAlerts: json['restockAlerts'] != false,
      securityAlerts: json['securityAlerts'] != false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'allowPushNotifications': allowPushNotifications,
      'pauseAll': pauseAll,
      'orderUpdates': orderUpdates,
      'promotions': promotions,
      'restockAlerts': restockAlerts,
      'securityAlerts': securityAlerts,
    };
  }

  NotificationPreferencesModel copyWith({
    bool? allowPushNotifications,
    bool? pauseAll,
    bool? orderUpdates,
    bool? promotions,
    bool? restockAlerts,
    bool? securityAlerts,
  }) {
    return NotificationPreferencesModel(
      allowPushNotifications:
          allowPushNotifications ?? this.allowPushNotifications,
      pauseAll: pauseAll ?? this.pauseAll,
      orderUpdates: orderUpdates ?? this.orderUpdates,
      promotions: promotions ?? this.promotions,
      restockAlerts: restockAlerts ?? this.restockAlerts,
      securityAlerts: securityAlerts ?? this.securityAlerts,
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
      );
}
