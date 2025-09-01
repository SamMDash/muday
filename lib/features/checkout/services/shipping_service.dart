import 'package:flutter/foundation.dart';

/// Comprehensive shipping calculation service
class ShippingService {
  // Shipping zones based on distance from distribution center
  static const Map<String, double> _shippingZoneMultipliers = {
    'zone_1': 1.0,    // Local/nearby states
    'zone_2': 1.2,    // Regional
    'zone_3': 1.5,    // Cross-country
    'zone_4': 2.0,    // Alaska/Hawaii
    'international': 3.0, // International
  };

  // Base shipping costs by method
  static const Map<ShippingMethod, double> _baseCosts = {
    ShippingMethod.standard: 5.99,
    ShippingMethod.expedited: 9.99,
    ShippingMethod.overnight: 19.99,
    ShippingMethod.twoDay: 12.99,
    ShippingMethod.pickup: 0.0,
  };

  // Weight thresholds and additional costs
  static const double _weightThreshold = 5.0; // pounds
  static const double _additionalWeightCost = 2.0; // per additional pound

  // Free shipping thresholds by method
  static const Map<ShippingMethod, double> _freeShippingThresholds = {
    ShippingMethod.standard: 50.0,
    ShippingMethod.expedited: 100.0,
    ShippingMethod.twoDay: 75.0,
    ShippingMethod.overnight: 150.0,
    ShippingMethod.pickup: 0.0,
  };

  /// Calculate shipping options for given parameters
  static List<ShippingOption> calculateShippingOptions({
    required double subtotal,
    required double totalWeight,
    String country = 'US',
    String? state,
    String? postalCode,
    List<ShippingMethod> availableMethods = const [
      ShippingMethod.standard,
      ShippingMethod.expedited,
      ShippingMethod.twoDay,
      ShippingMethod.overnight,
      ShippingMethod.pickup,
    ],
  }) {
    final shippingZone = _getShippingZone(country: country, state: state);
    final options = <ShippingOption>[];

    for (final method in availableMethods) {
      final option = _calculateShippingForMethod(
        method: method,
        subtotal: subtotal,
        totalWeight: totalWeight,
        shippingZone: shippingZone,
        country: country,
      );
      options.add(option);
    }

    // Sort by price (cheapest first)
    options.sort((a, b) => a.cost.compareTo(b.cost));

    return options;
  }

  /// Calculate shipping for a specific method
  static ShippingOption _calculateShippingForMethod({
    required ShippingMethod method,
    required double subtotal,
    required double totalWeight,
    required String shippingZone,
    required String country,
  }) {
    // Base cost
    double cost = _baseCosts[method] ?? 0.0;

    // Apply zone multiplier
    final zoneMultiplier = _shippingZoneMultipliers[shippingZone] ?? 1.0;
    cost *= zoneMultiplier;

    // Apply weight-based pricing
    if (totalWeight > _weightThreshold) {
      final extraWeight = totalWeight - _weightThreshold;
      cost += extraWeight * _additionalWeightCost;
    }

    // Check for free shipping
    final freeShippingThreshold = _freeShippingThresholds[method] ?? double.infinity;
    final isFree = subtotal >= freeShippingThreshold || method == ShippingMethod.pickup;
    
    if (isFree && method != ShippingMethod.pickup) {
      cost = 0.0;
    }

    // Delivery time estimates
    final deliveryTime = _getDeliveryTime(method, shippingZone);

    return ShippingOption(
      method: method,
      cost: cost,
      deliveryTime: deliveryTime,
      isFree: isFree,
      isRecommended: _isRecommendedOption(method, subtotal, cost),
      description: _getMethodDescription(method),
      additionalInfo: _getAdditionalInfo(method, isFree, freeShippingThreshold, subtotal),
    );
  }

  /// Get shipping zone based on location
  static String _getShippingZone({required String country, String? state}) {
    if (country != 'US') {
      return 'international';
    }

    if (state == null) return 'zone_2';

    // Zone 1: Close to distribution centers (example: CA, NV, AZ)
    const zone1States = {'CA', 'NV', 'AZ', 'OR', 'WA'};
    
    // Zone 4: Alaska and Hawaii
    const zone4States = {'AK', 'HI'};

    if (zone4States.contains(state.toUpperCase())) {
      return 'zone_4';
    } else if (zone1States.contains(state.toUpperCase())) {
      return 'zone_1';
    } else {
      // Most continental US states are zone 2 or 3
      return 'zone_2'; // Simplified - could be more granular
    }
  }

  /// Get delivery time estimate
  static String _getDeliveryTime(ShippingMethod method, String shippingZone) {
    final zoneDelay = shippingZone == 'zone_4' ? 1 : 0; // Alaska/Hawaii add a day
    
    switch (method) {
      case ShippingMethod.standard:
        return '${5 + zoneDelay}-${7 + zoneDelay} business days';
      case ShippingMethod.expedited:
        return '${3 + zoneDelay}-${4 + zoneDelay} business days';
      case ShippingMethod.twoDay:
        return '${2 + zoneDelay} business days';
      case ShippingMethod.overnight:
        return '${1 + zoneDelay} business day';
      case ShippingMethod.pickup:
        return 'Available for pickup in 2-4 hours';
    }
  }

  /// Check if shipping option is recommended
  static bool _isRecommendedOption(ShippingMethod method, double subtotal, double cost) {
    // Recommend standard if it's free
    if (method == ShippingMethod.standard && cost == 0.0) {
      return true;
    }
    
    // Recommend two-day for orders over $75 if cost is reasonable
    if (method == ShippingMethod.twoDay && subtotal > 75 && cost <= 5.0) {
      return true;
    }
    
    return false;
  }

  /// Get method description
  static String _getMethodDescription(ShippingMethod method) {
    switch (method) {
      case ShippingMethod.standard:
        return 'Standard Shipping';
      case ShippingMethod.expedited:
        return 'Expedited Shipping';
      case ShippingMethod.twoDay:
        return '2-Day Express';
      case ShippingMethod.overnight:
        return 'Overnight Express';
      case ShippingMethod.pickup:
        return 'Store Pickup';
    }
  }

  /// Get additional information about the shipping option
  static String? _getAdditionalInfo(
    ShippingMethod method, 
    bool isFree, 
    double freeShippingThreshold, 
    double subtotal,
  ) {
    if (isFree && method != ShippingMethod.pickup) {
      return 'Free shipping applied';
    }
    
    if (!isFree && freeShippingThreshold != double.infinity) {
      final remaining = freeShippingThreshold - subtotal;
      if (remaining > 0 && remaining <= 25) {
        return 'Add \$${remaining.toStringAsFixed(2)} more for free shipping';
      }
    }
    
    if (method == ShippingMethod.pickup) {
      return 'Save on shipping costs';
    }
    
    return null;
  }

  /// Calculate total weight from cart items
  static double calculateTotalWeight(List<WeightedItem> items) {
    return items.fold(0.0, (total, item) => total + (item.weight * item.quantity));
  }

  /// Get recommended shipping method based on order characteristics
  static ShippingMethod getRecommendedMethod({
    required double subtotal,
    required List<ShippingOption> options,
    bool isUrgent = false,
  }) {
    if (isUrgent) {
      return ShippingMethod.overnight;
    }

    // Find free standard shipping
    final freeStandard = options.firstWhere(
      (option) => option.method == ShippingMethod.standard && option.isFree,
      orElse: () => options.first,
    );

    if (freeStandard.isFree) {
      return ShippingMethod.standard;
    }

    // Return cheapest option
    return options.first.method;
  }

  /// Validate shipping calculation for debugging
  static void validateShippingCalculation(ShippingOption option) {
    if (kDebugMode) {
      if (option.cost < 0) {
        debugPrint('Invalid shipping cost: ${option.cost}');
      }
      
      if (option.isFree && option.cost > 0) {
        debugPrint('Inconsistent free shipping flag for ${option.method}');
      }
    }
  }
}

/// Shipping method types
enum ShippingMethod {
  standard,
  expedited,
  twoDay,
  overnight,
  pickup,
}

/// Complete shipping option with all details
class ShippingOption {
  final ShippingMethod method;
  final double cost;
  final String deliveryTime;
  final bool isFree;
  final bool isRecommended;
  final String description;
  final String? additionalInfo;

  const ShippingOption({
    required this.method,
    required this.cost,
    required this.deliveryTime,
    required this.isFree,
    required this.isRecommended,
    required this.description,
    this.additionalInfo,
  });

  /// Get formatted cost string
  String get formattedCost {
    if (isFree) return 'FREE';
    return '\$${cost.toStringAsFixed(2)}';
  }

  /// Get method priority for sorting (lower is better)
  int get priority {
    switch (method) {
      case ShippingMethod.pickup:
        return 0;
      case ShippingMethod.standard:
        return 1;
      case ShippingMethod.twoDay:
        return 2;
      case ShippingMethod.expedited:
        return 3;
      case ShippingMethod.overnight:
        return 4;
    }
  }
}

/// Item with weight information for shipping calculation
class WeightedItem {
  final String id;
  final double weight; // in pounds
  final int quantity;

  const WeightedItem({
    required this.id,
    required this.weight,
    required this.quantity,
  });
}

/// Shipping calculation details for debugging and display
class ShippingDetails {
  final List<ShippingOption> options;
  final ShippingOption selectedOption;
  final double totalWeight;
  final String shippingZone;

  const ShippingDetails({
    required this.options,
    required this.selectedOption,
    required this.totalWeight,
    required this.shippingZone,
  });

  /// Get cheapest shipping option
  ShippingOption get cheapestOption => options.reduce(
    (a, b) => a.cost < b.cost ? a : b,
  );

  /// Get fastest shipping option
  ShippingOption get fastestOption => options.reduce(
    (a, b) => a.priority > b.priority ? a : b,
  );
}