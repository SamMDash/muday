import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/features/subscription/data/models/subscription_model.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/shared/services/logger_service.dart';

/// State class for subscription management.
class SubscriptionState {
  final SubscriptionModel? subscription;
  final bool isLoading;
  final String? errorMessage;

  const SubscriptionState({
    this.subscription,
    this.isLoading = false,
    this.errorMessage,
  });

  bool get isPreviewMode =>
      subscription == null || !subscription!.hasFullAccess;

  bool get hasFullAccess => subscription?.hasFullAccess ?? false;

  SubscriptionState copyWith({
    SubscriptionModel? subscription,
    bool? isLoading,
    String? errorMessage,
  }) {
    return SubscriptionState(
      subscription: subscription ?? this.subscription,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

final subscriptionServiceProvider =
    StateNotifierProvider<SubscriptionService, SubscriptionState>((ref) {
  final authState = ref.watch(authServiceProvider);
  return SubscriptionService(ref, authState.isAuthenticated);
});

/// Reads the authoritative subscription records written by the verified
/// Apple/Google purchase and webhook functions. This deliberately avoids the
/// legacy /subscriptions/me REST endpoint, which is not part of this
/// Supabase-backed project.
class SubscriptionService extends StateNotifier<SubscriptionState> {
  final Ref ref;
  final bool isAuthenticated;
  final SupabaseClient _supabase = Supabase.instance.client;

  SubscriptionService(this.ref, this.isAuthenticated)
      : super(const SubscriptionState()) {
    _initialize();
  }

  static const Map<String, bool> _memberFeatures = {
    'limited_products': false,
    'limited_search': false,
    'checkout_enabled': true,
    'orders_enabled': true,
    'wishlist_enabled': true,
    'messaging_enabled': true,
    'full_catalogue': true,
  };

  Future<void> _initialize() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      if (!isAuthenticated) {
        state = SubscriptionState(
          subscription: SubscriptionModel.preview(),
        );
        return;
      }

      final authState = ref.read(authServiceProvider);
      final userId = authState.user?.id;
      if (userId == null || userId.isEmpty) {
        state = SubscriptionState(
          subscription: SubscriptionModel.preview(),
        );
        return;
      }

      // The registration membership is a buyer-only requirement. Sellers and
      // administrators retain their role access without a buyer subscription.
      if (authState.user!.role.toLowerCase() != 'buyer') {
        state = SubscriptionState(
          subscription: SubscriptionModel(
            id: 'role-access-$userId',
            userId: userId,
            tier: SubscriptionTier.enterprise,
            isActive: true,
            features: _memberFeatures,
          ),
        );
        return;
      }

      if (authState.pendingRegistrationFee) {
        state = SubscriptionState(
          subscription: SubscriptionModel.preview(),
        );
        return;
      }

      // The RPC is the authoritative entitlement check and includes the
      // supported grace-period and legacy membership rules.
      final activeResult = await _supabase.rpc(
        'has_active_membership',
        params: {'p_user_id': userId},
      );
      final hasActiveMembership = activeResult == true;

      final rows = await _supabase
          .from('buyer_subscriptions')
          .select(
            'id, status, current_period_starts_at, current_period_ends_at, '
            'grace_period_ends_at, revoked_at, provider, product_id',
          )
          .eq('user_id', userId)
          .order('current_period_ends_at', ascending: false);

      final activeRows = rows
          .map((row) => Map<String, dynamic>.from(row))
          .where(_isCurrentEntitlement)
          .toList();

      if (hasActiveMembership && activeRows.isNotEmpty) {
        // More than one provider can be linked to an account. Select a valid
        // current entitlement rather than letting an expired/revoked row from
        // another store hide an active membership.
        final row = activeRows.first;
        final periodEnd = _parseDate(row['current_period_ends_at']);
        final graceEnd = _parseDate(row['grace_period_ends_at']);

        state = SubscriptionState(
          subscription: SubscriptionModel(
            id: (row['id'] ?? '').toString(),
            userId: userId,
            tier: SubscriptionTier.basic,
            startDate: _parseDate(row['current_period_starts_at']),
            expiryDate: periodEnd ?? graceEnd,
            isActive: true,
            features: _memberFeatures,
          ),
        );
        return;
      }

      // Backward compatibility for buyers whose membership predates the
      // buyer_subscriptions table. The RPC has already verified entitlement.
      if (hasActiveMembership) {
        final profile = await _supabase
            .from('buyer_profiles')
            .select('membership_expires_at')
            .eq('id', userId)
            .maybeSingle();

        state = SubscriptionState(
          subscription: SubscriptionModel(
            id: 'legacy-membership-$userId',
            userId: userId,
            tier: SubscriptionTier.basic,
            expiryDate: _parseDate(profile?['membership_expires_at']),
            isActive: true,
            features: _memberFeatures,
          ),
        );
        return;
      }

      state = SubscriptionState(
        subscription: SubscriptionModel.preview(),
      );
    } catch (e, stack) {
      LoggerService.logError(
        'SubscriptionService: Failed to load verified membership',
        error: e,
        stackTrace: stack,
      );
      // Fail closed: a backend/network error never grants full access.
      state = SubscriptionState(
        subscription: SubscriptionModel.preview(),
        errorMessage: 'Unable to verify membership. Please try again.',
      );
    }
  }

  bool _isCurrentEntitlement(Map<String, dynamic> row) {
    final status = (row['status'] ?? '').toString();
    if (row['revoked_at'] != null) return false;

    final now = DateTime.now();
    final periodEnd = _parseDate(row['current_period_ends_at']);
    final graceEnd = _parseDate(row['grace_period_ends_at']);
    final periodValid = periodEnd != null && periodEnd.isAfter(now);
    final graceValid = status == 'in_grace_period' &&
        (graceEnd == null || graceEnd.isAfter(now));

    return ((status == 'active' || status == 'cancelled') && periodValid) ||
        graceValid;
  }

  DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    try {
      return DateTime.parse(value.toString()).toLocal();
    } catch (_) {
      return null;
    }
  }

  Future<void> refresh() => _initialize();

  bool hasFeature(String featureName) =>
      state.subscription?.features[featureName] ?? false;

  int? getProductLimit() => state.hasFullAccess ? null : 6;

  bool canCheckout() => hasFeature('checkout_enabled');
  bool canViewOrders() => hasFeature('orders_enabled');
  bool canUseWishlist() => hasFeature('wishlist_enabled');
}

final isPreviewModeProvider = Provider<bool>((ref) {
  return ref.watch(subscriptionServiceProvider).isPreviewMode;
});

final hasFullAccessProvider = Provider<bool>((ref) {
  return ref.watch(subscriptionServiceProvider).hasFullAccess;
});
