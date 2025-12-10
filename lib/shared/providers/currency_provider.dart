import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Currency model
class Currency {
  final String code; // e.g., 'USD', 'EUR', 'GBP'
  final String symbol; // e.g., '$', '€', '£'
  final String displayName; // e.g., 'US Dollar'
  final String countryName; // e.g., 'United States'
  final String flag; // emoji flag
  final double
  exchangeRate; // rate relative to USD (1 USD = X in this currency)

  const Currency({
    required this.code,
    required this.symbol,
    required this.displayName,
    required this.countryName,
    required this.flag,
    required this.exchangeRate,
  });

  String get formattedName => '$countryName ($code)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Currency &&
          runtimeType == other.runtimeType &&
          code == other.code;

  @override
  int get hashCode => code.hashCode;
}

/// Supported currencies
final supportedCurrencies = [
  Currency(
    code: 'USD',
    symbol: '\$',
    displayName: 'US Dollar',
    countryName: 'United States',
    flag: '🇺🇸',
    exchangeRate: 1.0,
  ),
  Currency(
    code: 'EUR',
    symbol: '€',
    displayName: 'Euro',
    countryName: 'European Union',
    flag: '🇪🇺',
    exchangeRate: 0.92,
  ),
  Currency(
    code: 'GBP',
    symbol: '£',
    displayName: 'British Pound',
    countryName: 'United Kingdom',
    flag: '🇬🇧',
    exchangeRate: 0.79,
  ),
  Currency(
    code: 'CAD',
    symbol: 'C\$',
    displayName: 'Canadian Dollar',
    countryName: 'Canada',
    flag: '🇨🇦',
    exchangeRate: 1.36,
  ),
  Currency(
    code: 'AUD',
    symbol: 'A\$',
    displayName: 'Australian Dollar',
    countryName: 'Australia',
    flag: '🇦🇺',
    exchangeRate: 1.53,
  ),
  Currency(
    code: 'CHF',
    symbol: 'CHF',
    displayName: 'Swiss Franc',
    countryName: 'Switzerland',
    flag: '🇨🇭',
    exchangeRate: 0.87,
  ),
  Currency(
    code: 'JPY',
    symbol: '¥',
    displayName: 'Japanese Yen',
    countryName: 'Japan',
    flag: '🇯🇵',
    exchangeRate: 149.5,
  ),
  Currency(
    code: 'CNY',
    symbol: '¥',
    displayName: 'Chinese Yuan',
    countryName: 'China',
    flag: '🇨🇳',
    exchangeRate: 7.24,
  ),
  Currency(
    code: 'INR',
    symbol: '₹',
    displayName: 'Indian Rupee',
    countryName: 'India',
    flag: '🇮🇳',
    exchangeRate: 83.12,
  ),
  Currency(
    code: 'AED',
    symbol: 'د.إ',
    displayName: 'UAE Dirham',
    countryName: 'United Arab Emirates',
    flag: '🇦🇪',
    exchangeRate: 3.67,
  ),
  Currency(
    code: 'ETB',
    symbol: 'Br',
    displayName: 'Ethiopian Birr',
    countryName: 'Ethiopia',
    flag: '🇪🇹',
    exchangeRate: 128.5,
  ),
  Currency(
    code: 'ZAR',
    symbol: 'R',
    displayName: 'South African Rand',
    countryName: 'South Africa',
    flag: '🇿🇦',
    exchangeRate: 18.5,
  ),
];

/// State notifier for currency management
class CurrencyNotifier extends StateNotifier<Currency> {
  static const String _currencyKey = 'selected_currency';

  CurrencyNotifier(this._prefs) : super(_loadInitialCurrency(_prefs));

  final SharedPreferences _prefs;

  /// Load initial currency from SharedPreferences or use default (USD)
  static Currency _loadInitialCurrency(SharedPreferences prefs) {
    final savedCode = prefs.getString(_currencyKey) ?? 'USD';
    try {
      return supportedCurrencies.firstWhere(
        (c) => c.code == savedCode,
        orElse: () => supportedCurrencies.first,
      );
    } catch (e) {
      return supportedCurrencies.first; // USD as default
    }
  }

  /// Change the selected currency
  Future<void> setCurrency(Currency currency) async {
    state = currency;
    await _prefs.setString(_currencyKey, currency.code);
  }

  /// Get currency by code
  Currency? getCurrencyByCode(String code) {
    try {
      return supportedCurrencies.firstWhere((c) => c.code == code);
    } catch (e) {
      return null;
    }
  }
}

/// Provider for SharedPreferences (needed for CurrencyNotifier)
final sharedPreferencesProvider = FutureProvider<SharedPreferences>((
  ref,
) async {
  return SharedPreferences.getInstance();
});

/// Provider for currency state
final currencyProvider = StateNotifierProvider<CurrencyNotifier, Currency>((
  ref,
) {
  final prefs = ref
      .watch(sharedPreferencesProvider)
      .maybeWhen(data: (prefs) => prefs, orElse: () => null);

  if (prefs == null) {
    // Return default currency while SharedPreferences is loading
    return CurrencyNotifier(
      SharedPreferences.getInstance() as SharedPreferences,
    );
  }

  return CurrencyNotifier(prefs);
});

/// Provider for currency conversion service
final currencyConverterProvider = Provider<CurrencyConverter>((ref) {
  final currency = ref.watch(currencyProvider);
  return CurrencyConverter(currency);
});

/// Service for converting prices between currencies
class CurrencyConverter {
  final Currency targetCurrency;

  CurrencyConverter(this.targetCurrency);

  /// Convert price from USD to target currency
  double convertFromUSD(double priceInUSD) {
    return priceInUSD * targetCurrency.exchangeRate;
  }

  /// Convert price from source currency to target currency
  double convert(double price, String sourceCurrencyCode) {
    // First convert to USD, then to target currency
    final sourceCurrency = supportedCurrencies.firstWhere(
      (c) => c.code == sourceCurrencyCode,
      orElse: () => supportedCurrencies[0], // Default to USD
    );

    final priceInUSD = price / sourceCurrency.exchangeRate;
    return convertFromUSD(priceInUSD);
  }

  /// Format price with currency symbol
  String formatPrice(double price) {
    // Round to 2 decimal places
    final roundedPrice = double.parse(price.toStringAsFixed(2));

    // Format based on currency code (some currencies use different decimal places)
    String formattedAmount;
    if (targetCurrency.code == 'JPY' || targetCurrency.code == 'KRW') {
      // No decimal places for these currencies
      formattedAmount = roundedPrice.toStringAsFixed(0);
    } else {
      formattedAmount = roundedPrice.toStringAsFixed(2);
    }

    // Return formatted string (adjust position based on currency)
    return '${targetCurrency.symbol} $formattedAmount';
  }

  /// Format price without symbol (just amount)
  String formatAmount(double price) {
    if (targetCurrency.code == 'JPY' || targetCurrency.code == 'KRW') {
      return price.toStringAsFixed(0);
    }
    return price.toStringAsFixed(2);
  }
}
