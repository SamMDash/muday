import 'package:flutter/foundation.dart';

/// Tax calculation service with regional support
class TaxService {
  static const Map<String, double> _stateTaxRates = {
    'AL': 0.04,     // Alabama
    'AK': 0.0,      // Alaska
    'AZ': 0.056,    // Arizona
    'AR': 0.065,    // Arkansas
    'CA': 0.0725,   // California
    'CO': 0.029,    // Colorado
    'CT': 0.0635,   // Connecticut
    'DE': 0.0,      // Delaware
    'FL': 0.06,     // Florida
    'GA': 0.04,     // Georgia
    'HI': 0.04,     // Hawaii
    'ID': 0.06,     // Idaho
    'IL': 0.0625,   // Illinois
    'IN': 0.07,     // Indiana
    'IA': 0.06,     // Iowa
    'KS': 0.065,    // Kansas
    'KY': 0.06,     // Kentucky
    'LA': 0.045,    // Louisiana
    'ME': 0.055,    // Maine
    'MD': 0.06,     // Maryland
    'MA': 0.0625,   // Massachusetts
    'MI': 0.06,     // Michigan
    'MN': 0.06875,  // Minnesota
    'MS': 0.07,     // Mississippi
    'MO': 0.04225,  // Missouri
    'MT': 0.0,      // Montana
    'NE': 0.055,    // Nebraska
    'NV': 0.0685,   // Nevada
    'NH': 0.0,      // New Hampshire
    'NJ': 0.06625,  // New Jersey
    'NM': 0.05125,  // New Mexico
    'NY': 0.08,     // New York
    'NC': 0.0475,   // North Carolina
    'ND': 0.05,     // North Dakota
    'OH': 0.0575,   // Ohio
    'OK': 0.045,    // Oklahoma
    'OR': 0.0,      // Oregon
    'PA': 0.06,     // Pennsylvania
    'RI': 0.07,     // Rhode Island
    'SC': 0.06,     // South Carolina
    'SD': 0.045,    // South Dakota
    'TN': 0.07,     // Tennessee
    'TX': 0.0625,   // Texas
    'UT': 0.0485,   // Utah
    'VT': 0.06,     // Vermont
    'VA': 0.053,    // Virginia
    'WA': 0.065,    // Washington
    'WV': 0.06,     // West Virginia
    'WI': 0.05,     // Wisconsin
    'WY': 0.04,     // Wyoming
  };

  static const Map<String, double> _countryTaxRates = {
    'US': 0.05,     // Default US tax rate
    'CA': 0.13,     // Canada GST + average provincial tax
    'GB': 0.20,     // UK VAT
    'DE': 0.19,     // Germany VAT
    'FR': 0.20,     // France VAT
    'IT': 0.22,     // Italy VAT
    'ES': 0.21,     // Spain VAT
    'AU': 0.10,     // Australia GST
    'JP': 0.10,     // Japan consumption tax
    'BR': 0.17,     // Brazil average VAT
    'IN': 0.18,     // India GST
    'MX': 0.16,     // Mexico IVA
  };

  static const Set<String> _taxExemptCategories = {
    'food',
    'medicine',
    'medical',
    'prescription',
    'educational',
    'books',
    'periodicals',
  };

  /// Calculate tax for a given subtotal and address
  static TaxDetails calculateTax({
    required double subtotal,
    String? country = 'US',
    String? state,
    String? postalCode,
    List<TaxableItem> items = const [],
  }) {
    if (subtotal <= 0) {
      return TaxDetails(
        subtotal: subtotal,
        taxableAmount: 0,
        taxAmount: 0,
        totalAmount: subtotal,
        taxRate: 0,
        taxBreakdown: [],
      );
    }

    // Calculate tax-exempt amount
    double taxExemptAmount = 0;
    for (final item in items) {
      if (_isItemTaxExempt(item)) {
        taxExemptAmount += item.price * item.quantity;
      }
    }

    double taxableAmount = subtotal - taxExemptAmount;
    double taxRate = _getTaxRate(country: country, state: state);
    double taxAmount = taxableAmount * taxRate;

    return TaxDetails(
      subtotal: subtotal,
      taxableAmount: taxableAmount,
      taxExemptAmount: taxExemptAmount,
      taxAmount: taxAmount,
      totalAmount: subtotal + taxAmount,
      taxRate: taxRate,
      taxBreakdown: _calculateTaxBreakdown(
        taxableAmount: taxableAmount,
        taxRate: taxRate,
        country: country,
        state: state,
      ),
    );
  }

  /// Get tax rate for a location
  static double _getTaxRate({String? country, String? state}) {
    if (country == 'US' && state != null) {
      return _stateTaxRates[state.toUpperCase()] ?? 0.05; // Default US rate
    }
    
    return _countryTaxRates[country?.toUpperCase()] ?? 0.05; // Default rate
  }

  /// Check if an item is tax exempt
  static bool _isItemTaxExempt(TaxableItem item) {
    final category = item.category.toLowerCase();
    return _taxExemptCategories.contains(category);
  }

  /// Calculate detailed tax breakdown
  static List<TaxBreakdown> _calculateTaxBreakdown({
    required double taxableAmount,
    required double taxRate,
    String? country,
    String? state,
  }) {
    final breakdown = <TaxBreakdown>[];

    if (country == 'US' && state != null) {
      breakdown.add(TaxBreakdown(
        name: '$state State Tax',
        rate: taxRate,
        amount: taxableAmount * taxRate,
      ));
    } else if (country == 'CA') {
      // Canada has GST + Provincial tax
      final gst = taxableAmount * 0.05; // 5% GST
      final provincial = taxableAmount * (taxRate - 0.05); // Remaining is provincial
      
      breakdown.addAll([
        TaxBreakdown(name: 'GST', rate: 0.05, amount: gst),
        TaxBreakdown(name: 'Provincial Tax', rate: taxRate - 0.05, amount: provincial),
      ]);
    } else {
      final taxName = _getTaxName(country);
      breakdown.add(TaxBreakdown(
        name: taxName,
        rate: taxRate,
        amount: taxableAmount * taxRate,
      ));
    }

    return breakdown;
  }

  /// Get tax name by country
  static String _getTaxName(String? country) {
    switch (country?.toUpperCase()) {
      case 'GB':
        return 'VAT';
      case 'CA':
        return 'GST/HST';
      case 'AU':
        return 'GST';
      case 'JP':
        return 'Consumption Tax';
      case 'IN':
        return 'GST';
      default:
        return 'Tax';
    }
  }

  /// Validate tax calculation for debugging
  static void validateTaxCalculation(TaxDetails details) {
    if (kDebugMode) {
      final calculatedTotal = details.subtotal + details.taxAmount;
      final tolerance = 0.01; // 1 cent tolerance
      
      if ((calculatedTotal - details.totalAmount).abs() > tolerance) {
        debugPrint('Tax calculation validation failed:');
        debugPrint('  Subtotal: \$${details.subtotal.toStringAsFixed(2)}');
        debugPrint('  Tax: \$${details.taxAmount.toStringAsFixed(2)}');
        debugPrint('  Expected Total: \$${calculatedTotal.toStringAsFixed(2)}');
        debugPrint('  Actual Total: \$${details.totalAmount.toStringAsFixed(2)}');
      }
    }
  }
}

/// Represents an item for tax calculation
class TaxableItem {
  final String id;
  final String name;
  final String category;
  final double price;
  final int quantity;

  const TaxableItem({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.quantity,
  });
}

/// Detailed tax calculation result
class TaxDetails {
  final double subtotal;
  final double taxableAmount;
  final double taxExemptAmount;
  final double taxAmount;
  final double totalAmount;
  final double taxRate;
  final List<TaxBreakdown> taxBreakdown;

  const TaxDetails({
    required this.subtotal,
    required this.taxableAmount,
    this.taxExemptAmount = 0,
    required this.taxAmount,
    required this.totalAmount,
    required this.taxRate,
    required this.taxBreakdown,
  });

  /// Get formatted tax rate as percentage
  String get taxRatePercentage => '${(taxRate * 100).toStringAsFixed(1)}%';

  /// Check if any items are tax exempt
  bool get hasTaxExemptItems => taxExemptAmount > 0;
}

/// Individual tax component breakdown
class TaxBreakdown {
  final String name;
  final double rate;
  final double amount;

  const TaxBreakdown({
    required this.name,
    required this.rate,
    required this.amount,
  });

  String get ratePercentage => '${(rate * 100).toStringAsFixed(1)}%';
}