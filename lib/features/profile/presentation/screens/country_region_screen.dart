import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/shared/providers/currency_provider.dart';
import 'package:zemen/core/design/app_design_system.dart';

class CountryRegionScreen extends ConsumerStatefulWidget {
  const CountryRegionScreen({super.key});

  @override
  ConsumerState<CountryRegionScreen> createState() =>
      _CountryRegionScreenState();
}

class _CountryRegionScreenState extends ConsumerState<CountryRegionScreen> {
  late TextEditingController _searchController;
  List<Currency> filteredCurrencies = [];

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    filteredCurrencies = supportedCurrencies;
    _searchController.addListener(_filterCurrencies);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterCurrencies() {
    setState(() {
      if (_searchController.text.isEmpty) {
        filteredCurrencies = supportedCurrencies;
      } else {
        final query = _searchController.text.toLowerCase();
        filteredCurrencies =
            supportedCurrencies
                .where(
                  (currency) =>
                      currency.countryName.toLowerCase().contains(query) ||
                      currency.code.toLowerCase().contains(query) ||
                      currency.displayName.toLowerCase().contains(query),
                )
                .toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedCurrency = ref.watch(currencyProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back, color: Colors.black),
        ),
        title: const Text(
          'Currency & Region',
          style: TextStyle(
            color: Colors.black,
            fontSize: 18,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header section
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SELECT YOUR CURRENCY',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 16),

                // Current selection
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Text(
                        selectedCurrency.flag,
                        style: const TextStyle(fontSize: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              selectedCurrency.countryName,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: Colors.black,
                              ),
                            ),
                            Text(
                              selectedCurrency.displayName,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        selectedCurrency.code,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppDesignSystem.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Prices will be displayed in ${selectedCurrency.symbol}',
                  style: const TextStyle(fontSize: 14, color: Colors.grey),
                ),
                const SizedBox(height: 24),

                // Search field
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      hintText: 'Search currency or country',
                      hintStyle: TextStyle(color: Colors.grey),
                      border: InputBorder.none,
                      icon: Icon(Icons.search, color: Colors.grey),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Currencies list
          Expanded(
            child: ListView(
              children: [
                // Recommended section
                if (_searchController.text.isEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Text(
                      'Popular currencies',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  ...supportedCurrencies
                      .where(
                        (c) => ['USD', 'EUR', 'GBP', 'CAD'].contains(c.code),
                      )
                      .map(
                        (currency) => _buildCurrencyTile(
                          currency: currency,
                          isSelected: currency.code == selectedCurrency.code,
                          onTap: () {
                            ref
                                .read(currencyProvider.notifier)
                                .setCurrency(currency);
                            context.pop();
                          },
                        ),
                      ),
                  const Divider(),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Text(
                      'All currencies',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],

                // All currencies
                ...filteredCurrencies.map(
                  (currency) => _buildCurrencyTile(
                    currency: currency,
                    isSelected: currency.code == selectedCurrency.code,
                    onTap: () {
                      ref.read(currencyProvider.notifier).setCurrency(currency);
                      context.pop();
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrencyTile({
    required Currency currency,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        color: isSelected ? AppDesignSystem.secondary.withValues(alpha: 0.1) : Colors.white,
        child: Row(
          children: [
            Text(currency.flag, style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    currency.countryName,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.black,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                  Text(
                    currency.displayName,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  currency.code,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? AppDesignSystem.secondary : Colors.black,
                  ),
                ),
                Text(
                  currency.symbol,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
            if (isSelected) ...[
              const SizedBox(width: 12),
              const Icon(Icons.check_circle, color: AppDesignSystem.secondary, size: 24),
            ],
          ],
        ),
      ),
    );
  }
}
