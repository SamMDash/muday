/// Client-side coupon redemption stays disabled until the order transaction
/// validates and records discounts atomically on the server.
class CouponRedemptionPolicy {
  static const bool enabled = false;
  static const String unavailableMessage =
      'Promotional codes are temporarily unavailable. Discounts will only be shown when they can be verified and applied to your order.';
}
