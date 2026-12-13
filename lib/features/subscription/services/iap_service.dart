import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/core/utils/app_logger.dart';
import 'package:zemen/app/config/config.dart';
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
    final matches = products.where((p) => IAPProductIds.all.contains(p.id));
    return matches.isNotEmpty ? matches.first : null;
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

  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  IAPService(this._ref) : super(const IAPState()) {
    _initIAP();
  }

  Future<void> _initIAP() async {
    try {
      if (kIsWeb) {
        state = state.copyWith(
          isAvailable: false,
          isLoading: false,
          errorMessage: 'In-app purchases are only supported on iOS and Android devices.',
        );
        return;
      }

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

    // Bind purchase to authenticated user account (appAccountToken on iOS, obfuscatedAccountId on Android)
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null || !_uuidRegex.hasMatch(userId)) {
      state = state.copyWith(
        isPurchasing: false,
        errorMessage: 'A valid authenticated account is required to make a purchase.',
      );
      return false;
    }

    final PurchaseParam purchaseParam = PurchaseParam(
      productDetails: targetProduct,
      applicationUserName: userId,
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
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null || !_uuidRegex.hasMatch(userId)) {
        state = state.copyWith(
          isPurchasing: false,
          errorMessage: 'A valid authenticated account is required to restore purchases.',
        );
        return;
      }
      await _iap.restorePurchases(applicationUserName: userId);
      // Store restore results arrive on purchaseStream; do not leave the
      // registration screen spinning when the store has nothing to restore.
      state = state.copyWith(isPurchasing: false);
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

  /// Verify purchase with Supabase backend and activate user membership (fail-closed)
  Future<bool> _verifyAndFulfillPurchase(PurchaseDetails purchaseDetails) async {
    try {
      final supabase = Supabase.instance.client;
      final session = supabase.auth.currentSession;
      
      if (session == null) {
        AppLogger.error('Cannot verify IAP: No authenticated user session.');
        state = state.copyWith(
          isPurchasing: false,
          errorMessage: 'You must be signed in to activate your membership.',
        );
        return false;
      }

      if (purchaseDetails.purchaseID == null || purchaseDetails.purchaseID!.trim().isEmpty) {
        AppLogger.error('Cannot verify IAP: Missing transaction identifier from store.');
        state = state.copyWith(
          isPurchasing: false,
          errorMessage: 'Store transaction identifier is missing. Please retry your purchase.',
        );
        return false;
      }

      // Invoke server-side receipt validation
      final response = await supabase.functions.invoke(
        'validate-iap-receipt',
        body: {
          'platform': kIsWeb ? 'web' : (Platform.isIOS ? 'ios' : 'android'),
          'productId': purchaseDetails.productID,
          'transactionId': purchaseDetails.purchaseID,
          'verificationData': purchaseDetails.verificationData.serverVerificationData,
          'source': purchaseDetails.verificationData.source,
          if (Platform.isAndroid)
            'packageName': AppConfig.environment == 'development'
                ? SupabaseConfig.androidPackageNameDebug
                : SupabaseConfig.androidPackageNameRelease,
        },
      );

      final data = response.data;
      final isSuccess = response.status == 200 &&
          data is Map<String, dynamic> &&
          data['success'] == true;

      if (!isSuccess) {
        final errorMsg = (data is Map<String, dynamic> && data['error'] != null)
            ? data['error'].toString()
            : 'Receipt verification failed on server.';
        AppLogger.error('IAP server validation failed: $errorMsg (status: ${response.status})');
        state = state.copyWith(
          isPurchasing: false,
          errorMessage: 'Purchase verification failed: $errorMsg',
        );
        return false;
      }

      // The backend has verified the store transaction and synchronized the
      // authoritative membership row. Confirm that both the profile projection
      // and entitlement query now reflect the purchase before reporting success.
      final refreshedProfile = await _ref
          .read(authServiceProvider.notifier)
          .refreshCurrentUserProfile();
      await _ref.read(subscriptionServiceProvider.notifier).refresh();

      final hasVerifiedEntitlement =
          _ref.read(subscriptionServiceProvider).hasFullAccess;
      if (refreshedProfile?.registrationFeePaid != true ||
          !hasVerifiedEntitlement) {
        AppLogger.error(
          'IAP verified but local entitlement refresh did not confirm full access.',
        );
        state = state.copyWith(
          isPurchasing: false,
          errorMessage:
              'Your purchase was received, but account access is still syncing. Restore purchases or try again shortly.',
        );
        return false;
      }

      return true;
    } catch (e, st) {
      AppLogger.error('Failed to verify and fulfill IAP', e, st);
      state = state.copyWith(
        isPurchasing: false,
        errorMessage: 'Unable to verify purchase with server: $e',
      );
      return false;
    }
  }

  /// Clears the one-shot success signal after the registration UI handles it.
  void consumePurchaseSuccess() {
    if (state.purchaseSuccess) {
      state = state.copyWith(purchaseSuccess: false);
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

