/// Creates a private, per-account cache key for locally stored order history.
class OrderHistoryCacheKey {
  const OrderHistoryCacheKey._();

  static String forUser(String userId) {
    final normalized = userId.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(userId, 'userId', 'User ID cannot be empty.');
    }
    return 'orderHistory_$normalized';
  }
}
