import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/subscription/data/models/subscription_model.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/shared/services/logger_service.dart';
import 'package:zemen/core/services/api/api_service.dart';
import 'package:zemen/app/config/config.dart';

/// State class for subscription management
class SubscriptionState {
  final SubscriptionModel? subscription;
  final bool isLoading;
  final String? errorMessage;

  const SubscriptionState({
    this.subscription,
    this.isLoading = false,
    this.errorMessage,
  });

  /// Check if user is in preview mode (not subscribed or not authenticated)
  bool get isPreviewMode {
    if (subscription == null) return true;
    return !subscription!.hasFullAccess;
  }

  /// Check if user has full access to the app
  bool get hasFullAccess => subscription?.hasFullAccess ?? false;

  SubscriptionState copyWith({
    SubscriptionModel? subscription,
    bool? isLoading,
    String? errorMessage,
  }) {
    return SubscriptionState(
      subscription: subscription ?? this.subscription,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

/// Provider for subscription service
final subscriptionServiceProvider =
    StateNotifierProvider<SubscriptionService, SubscriptionState>((ref) {
      final authState = ref.watch(authServiceProvider);
      return SubscriptionService(ref, authState.isAuthenticated);
    });

/// Service for managing user subscriptions
class SubscriptionService extends StateNotifier<SubscriptionState> {
  final Ref ref;
  final bool isAuthenticated;

  SubscriptionService(this.ref, this.isAuthenticated)
    : super(const SubscriptionState()) {
    _initialize();
  }

  /// Initialize subscription state based on authentication
  Future<void> _initialize() async {
    try {
      state = state.copyWith(isLoading: true);

      if (!isAuthenticated) {
        // Not authenticated - use preview/free subscription
        state = SubscriptionState(
          subscription: SubscriptionModel.preview(),
          isLoading: false,
        );
        return;
      }

      // Check if user has pending registration fee
      final authState = ref.read(authServiceProvider);
      if (authState.pendingRegistrationFee) {
        // Has pending fee - still in preview mode
        state = SubscriptionState(
          subscription: SubscriptionModel.preview(),
          isLoading: false,
        );
        return;
      }

      // Authenticated and no pending fees - fetch subscription from backend
      await _fetchSubscription();
    } catch (e, stack) {
      LoggerService.logError(
        'SubscriptionService: Failed to initialize',
        error: e,
        stackTrace: stack,
      );
      state = SubscriptionState(
        subscription: SubscriptionModel.preview(),
        isLoading: false,
        errorMessage: 'Failed to load subscription',
      );
    }
  }

  /// Fetch subscription from backend
  Future<void> _fetchSubscription() async {
    try {
      final authState = ref.read(authServiceProvider);

      if (authState.user == null) {
        state = SubscriptionState(
          subscription: SubscriptionModel.preview(),
          isLoading: false,
        );
        return;
      }

      // Call backend API to get subscription for current user
      final api = ref.read(apiServiceProvider);
      final url = ApiConfig.getUrl('/subscriptions/me');
      final response = await api.get(url);

      if (response.statusCode == 200) {
        dynamic payload = response.data;
        Map<String, dynamic> data;

        if (payload is Map && payload.containsKey('data')) {
          data = Map<String, dynamic>.from(payload['data'] as Map);
        } else if (payload is Map && payload.containsKey('subscription')) {
          data = Map<String, dynamic>.from(payload['subscription'] as Map);
        } else if (payload is Map) {
          data = Map<String, dynamic>.from(payload);
        } else {
          throw Exception('Unexpected subscription response format');
        }

        try {
          final subscription = SubscriptionModel.fromJson(data);
          state = SubscriptionState(subscription: subscription, isLoading: false);
        } catch (e, stack) {
          LoggerService.logError('Failed to parse subscription', error: e, stackTrace: stack);
          state = SubscriptionState(subscription: SubscriptionModel.preview(), isLoading: false, errorMessage: 'Failed to parse subscription');
        }
      } else {
        throw Exception('Failed to fetch subscription: ${response.statusCode}');
      }
    } catch (e, stack) {
      LoggerService.logError(
        'SubscriptionService: Failed to fetch subscription',
        error: e,
        stackTrace: stack,
      );
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load subscription',
      );
    }
  }

  /// Refresh subscription status
  Future<void> refresh() async {
    await _initialize();
  }

  /// Check if a specific feature is available
  bool hasFeature(String featureName) {
    return state.subscription?.features[featureName] ?? false;
  }

  /// Get product limit for current subscription
  int? getProductLimit() {
    if (state.hasFullAccess) return null; // Unlimited
    return 6; // Preview mode limit
  }

  /// Check if user can access checkout
  bool canCheckout() {
    return hasFeature('checkout_enabled');
  }

  /// Check if user can view orders
  bool canViewOrders() {
    return hasFeature('orders_enabled');
  }

  /// Check if user can use wishlist
  bool canUseWishlist() {
    return hasFeature('wishlist_enabled');
  }
}

/// Convenience provider to check if user is in preview mode
final isPreviewModeProvider = Provider<bool>((ref) {
  final subscriptionState = ref.watch(subscriptionServiceProvider);
  return subscriptionState.isPreviewMode;
});

/// Convenience provider to check if user has full access
final hasFullAccessProvider = Provider<bool>((ref) {
  final subscriptionState = ref.watch(subscriptionServiceProvider);
  return subscriptionState.hasFullAccess;
});
