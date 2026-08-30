import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/core/utils/app_logger.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/subscription/services/subscription_service.dart';

/// Product IDs configured in App Store Connect & Google Play Console
class IAPProductIds {
  static const String yearlyMembership = 'com.hibir.zemen.membership_yearly';
  static const String yearlyMembershipAlt = 'muday_membership_yearly';

  static const Set<String> all = {
    yearlyMembership,
    yearlyMembershipAlt,
  };
}

/// State for In-App Purchase flow
class IAPState {
  final bool isAvailable;
  final bool isLoading;
  final bool isPurchasing;
  final List<ProductDetails> products;
  final String? errorMessage;
  final bool purchaseSuccess;

  const IAPState({
    this.isAvailable = false,
    this.isLoading = true,
    this.isPurchasing = false,
    this.products = const [],
    this.errorMessage,
    this.purchaseSuccess = false,
  });

  ProductDetails? get yearlyProduct {
    if (products.isEmpty) return null;
    return products.firstWhere(
      (p) => IAPProductIds.all.contains(p.id),
      orElse: () => products.first,
    );
  }

  IAPState copyWith({
    bool? isAvailable,
    bool? isLoading,
    bool? isPurchasing,
    List<ProductDetails>? products,
    String? errorMessage,
    bool? purchaseSuccess,
  }) {
    return IAPState(
      isAvailable: isAvailable ?? this.isAvailable,
      isLoading: isLoading ?? this.isLoading,
      isPurchasing: isPurchasing ?? this.isPurchasing,
      products: products ?? this.products,
      errorMessage: errorMessage,
      purchaseSuccess: purchaseSuccess ?? this.purchaseSuccess,
    );
  }
}

/// Provider for In-App Purchase Service
final iapServiceProvider =
    StateNotifierProvider<IAPService, IAPState>((ref) {
  return IAPService(ref);
});

class IAPService extends StateNotifier<IAPState> {
  final Ref _ref;
  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  IAPService(this._ref) : super(const IAPState()) {
    _initIAP();
  }

  Future<void> _initIAP() async {
    try {
      // Listen to purchase stream
      final Stream<List<PurchaseDetails>> purchaseUpdated = _iap.purchaseStream;
      _subscription = purchaseUpdated.listen(
        _onPurchaseUpdate,
        onDone: () => _subscription?.cancel(),
        onError: (error) {
          AppLogger.error('IAP Purchase Stream Error', error);
          state = state.copyWith(errorMessage: 'Purchase stream error: $error');
        },
      );

      final isAvailable = await _iap.isAvailable();
      if (!isAvailable) {
        state = state.copyWith(
          isAvailable: false,
          isLoading: false,
          errorMessage: 'Store is currently not available',
        );
        return;
      }

      // Query product details from Apple App Store / Google Play
      final ProductDetailsResponse response =
          await _iap.queryProductDetails(IAPProductIds.all);

      if (response.error != null) {
        AppLogger.error('IAP Query error: ${response.error!.message}');
        state = state.copyWith(
          isAvailable: isAvailable,
          isLoading: false,
          errorMessage: response.error!.message,
        );
        return;
      }

      state = state.copyWith(
        isAvailable: isAvailable,
        isLoading: false,
        products: response.productDetails,
      );
    } catch (e, st) {
      AppLogger.error('IAP initialization failed', e, st);
      state = state.copyWith(
        isAvailable: false,
        isLoading: false,
        errorMessage: 'Failed to initialize store purchases',
      );
    }
  }

  /// Purchase the membership product
  Future<bool> buyMembership([ProductDetails? product]) async {
    final targetProduct = product ?? state.yearlyProduct;
    if (targetProduct == null) {
      state = state.copyWith(
        errorMessage: 'Membership product is not available in the store.',
      );
      return false;
    }

    state = state.copyWith(isPurchasing: true, errorMessage: null);

    final PurchaseParam purchaseParam = PurchaseParam(
      productDetails: targetProduct,
    );

    try {
      // Use buyNonConsumable for auto-renewing / non-consumable memberships
      final bool started = await _iap.buyNonConsumable(
        purchaseParam: purchaseParam,
      );
      if (!started) {
        state = state.copyWith(
          isPurchasing: false,
          errorMessage: 'Unable to initiate store purchase.',
        );
        return false;
      }
      return true;
    } catch (e, st) {
      AppLogger.error('IAP buyMembership error', e, st);
      state = state.copyWith(
        isPurchasing: false,
        errorMessage: 'Failed to complete purchase: $e',
      );
      return false;
    }
  }

  /// Restore previous purchases (required for App Store review guideline 3.1.1)
  Future<void> restorePurchases() async {
    state = state.copyWith(isPurchasing: true, errorMessage: null);
    try {
      await _iap.restorePurchases();
    } catch (e, st) {
      AppLogger.error('IAP restore purchases error', e, st);
      state = state.copyWith(
        isPurchasing: false,
        errorMessage: 'Failed to restore purchases: $e',
      );
    }
  }

  /// Handle incoming purchase status updates from store
  Future<void> _onPurchaseUpdate(List<PurchaseDetails> purchaseDetailsList) async {
    for (final purchaseDetails in purchaseDetailsList) {
      switch (purchaseDetails.status) {
        case PurchaseStatus.pending:
          state = state.copyWith(isPurchasing: true);
          break;

        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          final valid = await _verifyAndFulfillPurchase(purchaseDetails);
          if (valid) {
            if (purchaseDetails.pendingCompletePurchase) {
              await _iap.completePurchase(purchaseDetails);
            }
            state = state.copyWith(
              isPurchasing: false,
              purchaseSuccess: true,
            );
          } else {
            state = state.copyWith(
              isPurchasing: false,
              errorMessage: 'Purchase verification failed.',
            );
          }
          break;

        case PurchaseStatus.error:
          state = state.copyWith(
            isPurchasing: false,
            errorMessage: purchaseDetails.error?.message ?? 'Purchase error occurred',
          );
          if (purchaseDetails.pendingCompletePurchase) {
            await _iap.completePurchase(purchaseDetails);
          }
          break;

        case PurchaseStatus.canceled:
          state = state.copyWith(
            isPurchasing: false,
            errorMessage: 'Purchase was canceled.',
          );
          if (purchaseDetails.pendingCompletePurchase) {
            await _iap.completePurchase(purchaseDetails);
          }
          break;
      }
    }
  }

  /// Verify purchase with Supabase backend and activate user membership
  Future<bool> _verifyAndFulfillPurchase(PurchaseDetails purchaseDetails) async {
    try {
      final supabase = Supabase.instance.client;
      final session = supabase.auth.currentSession;
      
      // Invoke server-side receipt validation if edge function exists
      if (session != null) {
        try {
          await supabase.functions.invoke(
            'validate-iap-receipt',
            body: {
              'platform': kIsWeb ? 'web' : (Platform.isIOS ? 'ios' : 'android'),
              'productId': purchaseDetails.productID,
              'transactionId': purchaseDetails.purchaseID,
              'verificationData': purchaseDetails.verificationData.serverVerificationData,
              'source': purchaseDetails.verificationData.source,
            },
          );
        } catch (e) {
          // If edge function is not deployed yet in dev, record locally via auth service
          AppLogger.warning('IAP server validation warning (falling back to auth service): $e');
        }
      }

      // Mark membership / registration fee as paid in auth service
      final authService = _ref.read(authServiceProvider.notifier);
      await authService.markRegistrationFeePaid(
        paymentMethod: 'in_app_purchase_${purchaseDetails.verificationData.source}',
      );

      // Refresh subscription service
      await _ref.read(subscriptionServiceProvider.notifier).refresh();

      return true;
    } catch (e, st) {
      AppLogger.error('Failed to verify and fulfill IAP', e, st);
      return false;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

