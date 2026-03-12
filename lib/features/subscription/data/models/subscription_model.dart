/// Subscription model for managing user subscription status
/// Tracks subscription tier, expiry, and feature access
class SubscriptionModel {
  final String id;
  final String userId;
  final SubscriptionTier tier;
  final DateTime? startDate;
  final DateTime? expiryDate;
  final bool isActive;
  final bool isTrialPeriod;
  final Map<String, bool> features;

  const SubscriptionModel({
    required this.id,
    required this.userId,
    required this.tier,
    this.startDate,
    this.expiryDate,
    required this.isActive,
    this.isTrialPeriod = false,
    this.features = const {},
  });

  /// Check if subscription is currently valid
  bool get isValid {
    if (!isActive) return false;
    if (expiryDate == null) return isActive;
    return DateTime.now().isBefore(expiryDate!);
  }

  /// Check if user has full access (subscribed and authenticated)
  bool get hasFullAccess => isValid && tier != SubscriptionTier.free;

  /// Days remaining in subscription
  int? get daysRemaining {
    if (expiryDate == null) return null;
    final difference = expiryDate!.difference(DateTime.now());
    return difference.inDays;
  }

  factory SubscriptionModel.fromJson(Map<String, dynamic> json) {
    return SubscriptionModel(
      id: json['id'] as String,
      userId: json['userId'] as String,
      tier: SubscriptionTier.fromString(json['tier'] as String),
      startDate:
          json['startDate'] != null
              ? DateTime.parse(json['startDate'] as String)
              : null,
      expiryDate:
          json['expiryDate'] != null
              ? DateTime.parse(json['expiryDate'] as String)
              : null,
      isActive: json['isActive'] as bool? ?? false,
      isTrialPeriod: json['isTrialPeriod'] as bool? ?? false,
      features:
          json['features'] != null
              ? Map<String, bool>.from(json['features'] as Map)
              : {},
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'tier': tier.name,
      'startDate': startDate?.toIso8601String(),
      'expiryDate': expiryDate?.toIso8601String(),
      'isActive': isActive,
      'isTrialPeriod': isTrialPeriod,
      'features': features,
    };
  }

  /// Create a free/preview subscription for non-authenticated users
  factory SubscriptionModel.preview() {
    return SubscriptionModel(
      id: 'preview',
      userId: 'guest',
      tier: SubscriptionTier.free,
      isActive: true,
      features: const {
        'limited_products': true,
        'limited_search': true,
        'no_checkout': true,
        'no_orders': true,
        'no_wishlist': true,
      },
    );
  }

  SubscriptionModel copyWith({
    String? id,
    String? userId,
    SubscriptionTier? tier,
    DateTime? startDate,
    DateTime? expiryDate,
    bool? isActive,
    bool? isTrialPeriod,
    Map<String, bool>? features,
  }) {
    return SubscriptionModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      tier: tier ?? this.tier,
      startDate: startDate ?? this.startDate,
      expiryDate: expiryDate ?? this.expiryDate,
      isActive: isActive ?? this.isActive,
      isTrialPeriod: isTrialPeriod ?? this.isTrialPeriod,
      features: features ?? this.features,
    );
  }
}

/// Subscription tiers available in the app
enum SubscriptionTier {
  free,
  basic,
  premium,
  enterprise;

  static SubscriptionTier fromString(String value) {
    switch (value.toLowerCase()) {
      case 'basic':
        return SubscriptionTier.basic;
      case 'premium':
        return SubscriptionTier.premium;
      case 'enterprise':
        return SubscriptionTier.enterprise;
      case 'free':
      default:
        return SubscriptionTier.free;
    }
  }

  String get displayName {
    switch (this) {
      case SubscriptionTier.free:
        return 'Free';
      case SubscriptionTier.basic:
        return 'Basic';
      case SubscriptionTier.premium:
        return 'Premium';
      case SubscriptionTier.enterprise:
        return 'Enterprise';
    }
  }
}
