import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/checkout/services/tax_service.dart';
import 'package:zemen/features/checkout/services/shipping_service.dart';
import 'package:zemen/features/checkout/services/discount_service.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';

class CheckoutState {
  final Map<String, dynamic>? shippingAddress;
  final String? paymentMethod;
  final double taxPrice;
  final double shippingPrice;
  final bool isLoading;
  final String? error;

  // Guest checkout support
  final bool isGuestCheckout;
  final Map<String, dynamic>? guestInfo;

  // Enhanced checkout features
  final TaxDetails? taxDetails;
  final List<ShippingOption> availableShippingOptions;
  final ShippingOption? selectedShippingOption;
  final DiscountResult? appliedDiscount;
  final String? discountCode;

  CheckoutState({
    this.shippingAddress,
    this.paymentMethod,
    this.taxPrice = 0.0,
    this.shippingPrice = 0.0,
    this.isLoading = false,
    this.error,
    this.isGuestCheckout = false,
    this.guestInfo,
    this.taxDetails,
    this.availableShippingOptions = const [],
    this.selectedShippingOption,
    this.appliedDiscount,
    this.discountCode,
  });

  CheckoutState copyWith({
    Map<String, dynamic>? shippingAddress,
    String? paymentMethod,
    double? taxPrice,
    double? shippingPrice,
    bool? isLoading,
    String? error,
    bool? isGuestCheckout,
    Map<String, dynamic>? guestInfo,
    TaxDetails? taxDetails,
    List<ShippingOption>? availableShippingOptions,
    ShippingOption? selectedShippingOption,
    DiscountResult? appliedDiscount,
    String? discountCode,
    bool clearDiscount = false,
  }) {
    return CheckoutState(
      shippingAddress: shippingAddress ?? this.shippingAddress,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      taxPrice: taxPrice ?? this.taxPrice,
      shippingPrice: shippingPrice ?? this.shippingPrice,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      isGuestCheckout: isGuestCheckout ?? this.isGuestCheckout,
      guestInfo: guestInfo ?? this.guestInfo,
      taxDetails: taxDetails ?? this.taxDetails,
      availableShippingOptions: availableShippingOptions ?? this.availableShippingOptions,
      selectedShippingOption: selectedShippingOption ?? this.selectedShippingOption,
      appliedDiscount: clearDiscount ? null : (appliedDiscount ?? this.appliedDiscount),
      discountCode: clearDiscount ? null : (discountCode ?? this.discountCode),
    );
  }
}


  /// Get total discount amount (product + shipping)
  double get totalDiscount => (appliedDiscount?.savings ?? 0.0);
  
  /// Get discounted subtotal
  double get discountedSubtotal => (appliedDiscount?.discountAmount ?? 0.0);
  
  /// Get effective shipping cost after discount
  double get effectiveShippingCost {
    final baseCost = selectedShippingOption?.cost ?? shippingPrice;
    final shippingDiscount = appliedDiscount?.shippingDiscount ?? 0.0;
    return (baseCost - shippingDiscount).clamp(0.0, double.infinity);
  }
  
  /// Check if checkout is ready to proceed
  bool get isReadyForCheckout {
    return shippingAddress != null && 
           paymentMethod != null && 
           selectedShippingOption != null &&
           !isLoading;
  }
}

final checkoutProviderNotifier = StateNotifierProvider<CheckoutNotifier, CheckoutState>((ref) {
  return CheckoutNotifier();
});

class CheckoutNotifier extends StateNotifier<CheckoutState> {
  CheckoutNotifier() : super(CheckoutState());

  // Save shipping address and recalculate everything
  void saveShippingAddress(Map<String, dynamic> address) {
    state = state.copyWith(shippingAddress: address);
    
    // Trigger recalculation of shipping and tax
    _recalculateShippingOptions();
    _recalculateTax();
  }

  // Save payment method
  void savePaymentMethod(String method) {
    state = state.copyWith(paymentMethod: method);
  }

  /// Enhanced tax calculation with regional support
  void calculateTax(double subtotal, {List<CartItem> items = const []}) {
    if (subtotal <= 0) {
      state = state.copyWith(taxPrice: 0.0, taxDetails: null);
      return;
    }

    final shippingAddress = state.shippingAddress;
    final country = shippingAddress?['country'] ?? 'US';
    final stateCode = shippingAddress?['state'];

    // Convert cart items to taxable items
    final taxableItems = items.map((item) => TaxableItem(
      id: item.id,
      name: item.name,
      category: item.category,
      price: item.price,
      quantity: item.quantity,
    )).toList();

    final taxDetails = TaxService.calculateTax(
      subtotal: subtotal,
      country: country,
      state: stateCode,
      items: taxableItems,
    );

    TaxService.validateTaxCalculation(taxDetails);

    state = state.copyWith(
      taxPrice: taxDetails.taxAmount,
      taxDetails: taxDetails,
    );
  }

  /// Enhanced shipping calculation with multiple options
  void calculateShipping(double subtotal, {List<CartItem> items = const []}) {
    _recalculateShippingOptions(subtotal: subtotal, items: items);
  }

  /// Recalculate shipping options based on current address and cart
  void _recalculateShippingOptions({double? subtotal, List<CartItem> items = const []}) {
    if (subtotal == null || subtotal <= 0) return;

    final shippingAddress = state.shippingAddress;
    if (shippingAddress == null) return;

    final country = shippingAddress['country'] ?? 'US';
    final stateCode = shippingAddress['state'];
    final postalCode = shippingAddress['postalCode'];

    // Calculate total weight (assuming 1 lb per item if no weight specified)
    final weightedItems = items.map((item) => WeightedItem(
      id: item.id,
      weight: 1.0, // Default weight - could be enhanced with real product weights
      quantity: item.quantity,
    )).toList();
    
    final totalWeight = ShippingService.calculateTotalWeight(weightedItems);

    final shippingOptions = ShippingService.calculateShippingOptions(
      subtotal: subtotal,
      totalWeight: totalWeight,
      country: country,
      state: stateCode,
      postalCode: postalCode,
    );

    // Auto-select recommended option or cheapest if none selected
    ShippingOption? selectedOption = state.selectedShippingOption;
    if (selectedOption == null || !shippingOptions.contains(selectedOption)) {
      selectedOption = shippingOptions.firstWhere(
        (option) => option.isRecommended,
        orElse: () => shippingOptions.first,
      );
    }

    state = state.copyWith(
      availableShippingOptions: shippingOptions,
      selectedShippingOption: selectedOption,
      shippingPrice: selectedOption.cost,
    );
  }

  /// Recalculate tax based on current state
  void _recalculateTax() {
    if (state.taxDetails != null) {
      calculateTax(state.taxDetails!.subtotal);
    }
  }

  /// Select a specific shipping option
  void selectShippingOption(ShippingOption option) {
    state = state.copyWith(
      selectedShippingOption: option,
      shippingPrice: option.cost,
    );
  }

  /// Apply discount code
  Future<void> applyDiscountCode(String code, {
    required double subtotal,
    required List<CartItem> cartItems,
    bool isFirstTimeCustomer = false,
    bool isStudentVerified = false,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      // Convert cart items to discountable items
      final discountableItems = cartItems.map((item) => DiscountableItem(
        id: item.id,
        name: item.name,
        category: item.category,
        price: item.price,
        quantity: item.quantity,
      )).toList();

      final result = DiscountService.applyDiscount(
        code: code,
        subtotal: subtotal,
        shippingCost: state.effectiveShippingCost,
        items: discountableItems,
        isFirstTimeCustomer: isFirstTimeCustomer,
        isStudentVerified: isStudentVerified,
      );

      DiscountService.debugDiscountCalculation(result);

      if (result.isValid) {
        state = state.copyWith(
          appliedDiscount: result,
          discountCode: code,
          isLoading: false,
        );
      } else {
        state = state.copyWith(
          error: result.errorMessage,
          isLoading: false,
        );
      }
    } catch (e) {
      state = state.copyWith(
        error: 'Failed to apply discount: ${e.toString()}',
        isLoading: false,
      );
    }
  }

  /// Remove applied discount
  void removeDiscount() {
    state = state.copyWith(clearDiscount: true);
  }

  /// Auto-apply best available discount
  Future<void> autoApplyBestDiscount({
    required double subtotal,
    required List<CartItem> cartItems,
    bool isFirstTimeCustomer = false,
    bool isStudentVerified = false,
  }) async {
    final discountableItems = cartItems.map((item) => DiscountableItem(
      id: item.id,
      name: item.name,
      category: item.category,
      price: item.price,
      quantity: item.quantity,
    )).toList();

    final bestDiscount = DiscountService.autoApplyBestDiscount(
      subtotal: subtotal,
      shippingCost: state.effectiveShippingCost,
      items: discountableItems,
      isFirstTimeCustomer: isFirstTimeCustomer,
      isStudentVerified: isStudentVerified,
    );

    if (bestDiscount != null && bestDiscount.isValid) {
      state = state.copyWith(
        appliedDiscount: bestDiscount,
        discountCode: bestDiscount.coupon?.code,
      );
    }
  }

  /// Get total amount including all calculations
  double getTotalAmount(double subtotal) {
    final discountAmount = state.appliedDiscount?.discountAmount ?? 0.0;
    final taxAmount = state.taxDetails?.taxAmount ?? state.taxPrice;
    final shippingAmount = state.effectiveShippingCost;
    
    return (subtotal - discountAmount) + taxAmount + shippingAmount;
  }

  // Enable guest checkout
  void enableGuestCheckout() {
    state = state.copyWith(isGuestCheckout: true);
  }

  // Save guest information
  void saveGuestInfo(Map<String, dynamic> guestInfo) {
    state = state.copyWith(
      guestInfo: guestInfo,
      isGuestCheckout: true,
    );
  }

  // Check if user wants to create account after guest checkout
  void convertGuestToUser(String email, String password) {
    // This would trigger account creation flow
    // Implementation depends on your backend requirements
  }

  // Reset checkout data
  void resetCheckout() {
    state = CheckoutState();
  }
}