import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CurrencyService extends ChangeNotifier {
  static final CurrencyService _instance = CurrencyService._internal();
  factory CurrencyService() => _instance;
  CurrencyService._internal();

  String _currentCurrency = 'USD';
  final Map<String, double> _exchangeRates = {
    'USD': 1.0,       // Base currency
    'EUR': 0.85,      // Euro
    'GBP': 0.73,      // British Pound
    'CAD': 1.25,      // Canadian Dollar
    'JPY': 110.0,     // Japanese Yen
    'AUD': 1.35,      // Australian Dollar
    'CHF': 0.92,      // Swiss Franc
    'CNY': 6.45,      // Chinese Yuan
    'INR': 74.5,      // Indian Rupee
    'BRL': 5.2,       // Brazilian Real
    'MXN': 20.1,      // Mexican Peso
    'KRW': 1180.0,    // South Korean Won
    'RUB': 73.5,      // Russian Ruble
    'ZAR': 14.8,      // South African Rand
    'SGD': 1.35,      // Singapore Dollar
  };

  final Map<String, String> _currencySymbols = {
    'USD': '\$',
    'EUR': '€',
    'GBP': '£',
    'CAD': 'C\$',
    'JPY': '¥',
    'AUD': 'A\$',
    'CHF': 'CHF ',
    'CNY': '¥',
    'INR': '₹',
    'BRL': 'R\$',
    'MXN': '\$',
    'KRW': '₩',
    'RUB': '₽',
    'ZAR': 'R',
    'SGD': 'S\$',
  };

  final Map<String, String> _currencyNames = {
    'USD': 'US Dollar',
    'EUR': 'Euro',
    'GBP': 'British Pound',
    'CAD': 'Canadian Dollar',
    'JPY': 'Japanese Yen',
    'AUD': 'Australian Dollar',
    'CHF': 'Swiss Franc',
    'CNY': 'Chinese Yuan',
    'INR': 'Indian Rupee',
    'BRL': 'Brazilian Real',
    'MXN': 'Mexican Peso',
    'KRW': 'South Korean Won',
    'RUB': 'Russian Ruble',
    'ZAR': 'South African Rand',
    'SGD': 'Singapore Dollar',
  };

  String get currentCurrency => _currentCurrency;
  
  Map<String, String> get supportedCurrencies => _currencyNames;
  
  List<String> get currencyCodes => _exchangeRates.keys.toList();

  /// Initialize the currency service and load saved currency
  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _currentCurrency = prefs.getString('selected_currency') ?? 'USD';
    notifyListeners();
  }

  /// Change the current currency
  Future<void> setCurrency(String currencyCode) async {
    if (_exchangeRates.containsKey(currencyCode)) {
      _currentCurrency = currencyCode;
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('selected_currency', currencyCode);
      
      notifyListeners();
    }
  }

  /// Convert amount from USD to current currency
  double convertFromUSD(double usdAmount) {
    final rate = _exchangeRates[_currentCurrency] ?? 1.0;
    return usdAmount * rate;
  }

  /// Convert amount from one currency to another
  double convert(double amount, String fromCurrency, String toCurrency) {
    final fromRate = _exchangeRates[fromCurrency] ?? 1.0;
    final toRate = _exchangeRates[toCurrency] ?? 1.0;
    
    // Convert to USD first, then to target currency
    final usdAmount = amount / fromRate;
    return usdAmount * toRate;
  }

  /// Format price with currency symbol
  String formatPrice(double price, {String? currencyCode}) {
    final currency = currencyCode ?? _currentCurrency;
    final symbol = _currencySymbols[currency] ?? '\$';
    final convertedPrice = currencyCode == null ? convertFromUSD(price) : price;
    
    // Format based on currency
    switch (currency) {
      case 'JPY':
      case 'KRW':
        return '$symbol${convertedPrice.toStringAsFixed(0)}';
      default:
        return '$symbol${convertedPrice.toStringAsFixed(2)}';
    }
  }

  /// Get currency symbol
  String getCurrencySymbol([String? currencyCode]) {
    return _currencySymbols[currencyCode ?? _currentCurrency] ?? '\$';
  }

  /// Get currency name
  String getCurrencyName([String? currencyCode]) {
    return _currencyNames[currencyCode ?? _currentCurrency] ?? 'US Dollar';
  }

  /// Get exchange rate for a currency
  double getExchangeRate(String currencyCode) {
    return _exchangeRates[currencyCode] ?? 1.0;
  }

  /// Update exchange rates (in a real app, this would fetch from an API)
  Future<void> updateExchangeRates() async {
    // In a real implementation, you would fetch rates from an API like:
    // - Exchange Rates API
    // - Fixer.io
    // - CurrencyAPI
    // - etc.
    
    // For now, we'll simulate an update
    await Future.delayed(const Duration(seconds: 1));
    
    // Mock rate updates (small random changes)
    final random = DateTime.now().millisecond / 1000.0;
    _exchangeRates.forEach((currency, rate) {
      if (currency != 'USD') {
        _exchangeRates[currency] = rate * (1 + (random - 0.5) * 0.01);
      }
    });
    
    notifyListeners();
  }

  /// Get popular currencies for quick selection
  List<String> getPopularCurrencies() {
    return ['USD', 'EUR', 'GBP', 'JPY', 'CAD', 'AUD'];
  }

  /// Format amount with appropriate decimal places
  String formatAmount(double amount, String currencyCode) {
    switch (currencyCode) {
      case 'JPY':
      case 'KRW':
        return amount.toStringAsFixed(0);
      default:
        return amount.toStringAsFixed(2);
    }
  }
}