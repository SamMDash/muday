import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/shared/providers/currency_provider.dart';

/// Widget to display a price with the selected currency
class PriceDisplay extends ConsumerWidget {
  final double price;
  final String?
  sourceCurrency; // Currency code of the input price (default USD)
  final TextStyle? style;
  final bool showSymbol;

  const PriceDisplay(
    this.price, {
    super.key,
    this.sourceCurrency = 'USD',
    this.style,
    this.showSymbol = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final converter = ref.watch(currencyConverterProvider);

    // Convert price to target currency
    final convertedPrice = converter.convert(price, sourceCurrency ?? 'USD');
    final formattedPrice = converter.formatPrice(convertedPrice);

    return Text(
      formattedPrice,
      style:
          style ?? const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
    );
  }
}

/// Widget to display just the amount without symbol
class PriceAmount extends ConsumerWidget {
  final double price;
  final String? sourceCurrency;
  final TextStyle? style;

  const PriceAmount(
    this.price, {
    super.key,
    this.sourceCurrency = 'USD',
    this.style,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final converter = ref.watch(currencyConverterProvider);

    // Convert price to target currency
    final convertedPrice = converter.convert(price, sourceCurrency ?? 'USD');
    final formattedAmount = converter.formatAmount(convertedPrice);

    return Text(
      formattedAmount,
      style:
          style ?? const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
    );
  }
}

/// Widget to display currency symbol
class CurrencySymbol extends ConsumerWidget {
  final TextStyle? style;

  const CurrencySymbol({super.key, this.style});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currency = ref.watch(currencyProvider);

    return Text(
      currency.symbol,
      style:
          style ?? const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
    );
  }
}
