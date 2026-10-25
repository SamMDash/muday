import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/shared/providers/currency_provider.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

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
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Background Pattern Layer
          Positioned.fill(
            child: Image.asset(
              'assets/images/ethiopian_pattern_bg.jpg',
              fit: BoxFit.cover,
            ),
          ),

          // Gradient Veil for readability
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppDesignSystem.warmCream.withValues(alpha: 0.85),
                    AppDesignSystem.warmCream.withValues(alpha: 0.95),
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                _buildAppBar(context),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 760),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: WebLayout.isDesktopWeb(context) ? 32 : 16,
                                vertical: 16,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Header section
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'SELECT YOUR\nCURRENCY',
                                          style: TextStyle(
                                            fontSize: WebLayout.isDesktopWeb(context) ? 36 : 28,
                                            fontWeight: FontWeight.w900,
                                            color: AppDesignSystem.warmBrown,
                                            height: 1.1,
                                            letterSpacing: -0.5,
                                          ),
                                        ),
                                        const SizedBox(height: 24),

                                        // Current selection
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(16),
                                          child: BackdropFilter(
                                            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                            child: Container(
                                              padding: const EdgeInsets.all(20),
                                              decoration: BoxDecoration(
                                                color: Colors.white.withValues(alpha: 0.6),
                                                borderRadius: BorderRadius.circular(16),
                                                border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
                                              ),
                                              child: Row(
                                                children: [
                                                  Text(
                                                    selectedCurrency.flag,
                                                    style: const TextStyle(fontSize: 32),
                                                  ),
                                                  const SizedBox(width: 16),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        Text(
                                                          selectedCurrency.countryName,
                                                          style: TextStyle(
                                                            fontSize: 18,
                                                            fontWeight: FontWeight.w800,
                                                            color: AppDesignSystem.warmBrown,
                                                          ),
                                                        ),
                                                        Text(
                                                          selectedCurrency.displayName,
                                                          style: TextStyle(
                                                            fontSize: 13,
                                                            color: AppDesignSystem.warmBrown.withValues(alpha: 0.6),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                                    decoration: BoxDecoration(
                                                      color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
                                                      borderRadius: BorderRadius.circular(8),
                                                    ),
                                                    child: Text(
                                                      selectedCurrency.code,
                                                      style: TextStyle(
                                                        fontSize: 14,
                                                        fontWeight: FontWeight.w900,
                                                        color: AppDesignSystem.warmGold,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            const Icon(Icons.info_outline, size: 14, color: AppDesignSystem.warmGold),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Prices will be displayed in ${selectedCurrency.symbol}',
                                              style: TextStyle(
                                                fontSize: 13, 
                                                color: AppDesignSystem.warmBrown.withValues(alpha: 0.7),
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 24),

                                        // Search field
                                        Container(
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(alpha: 0.6),
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.15)),
                                          ),
                                          child: TextField(
                                            controller: _searchController,
                                            style: const TextStyle(color: AppDesignSystem.warmBrown, fontWeight: FontWeight.w600),
                                            decoration: InputDecoration(
                                              hintText: 'Search currency or country',
                                              hintStyle: TextStyle(color: AppDesignSystem.warmBrown.withValues(alpha: 0.4)),
                                              border: InputBorder.none,
                                              prefixIcon: const Icon(Icons.search_rounded, color: AppDesignSystem.warmGold),
                                              contentPadding: const EdgeInsets.symmetric(vertical: 14),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Currencies list sections
                                  if (_searchController.text.isEmpty) ...[
                                    _buildSectionHeader('POPULAR CURRENCIES'),
                                    ...supportedCurrencies
                                        .where((c) => ['USD', 'EUR', 'GBP', 'CAD'].contains(c.code))
                                        .map((currency) => _buildCurrencyTile(
                                              currency: currency,
                                              isSelected: currency.code == selectedCurrency.code,
                                              onTap: () {
                                                ref.read(currencyProvider.notifier).setCurrency(currency);
                                                context.pop();
                                              },
                                            )),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                      child: Divider(
                                        height: 1,
                                        color: AppDesignSystem.outline.withValues(alpha: 0.1),
                                      ),
                                    ),
                                    _buildSectionHeader('ALL CURRENCIES'),
                                  ],

                                  // All filtered currencies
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
                                  const SizedBox(height: 40),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (WebLayout.isDesktopWeb(context)) ...[
                          const SizedBox(height: 40),
                          const WebFooter(),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w900,
          color: AppDesignSystem.warmBrown.withValues(alpha: 0.5),
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.transparent,
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppDesignSystem.warmBrown, size: 20),
            ),
            centerTitle: true,
            title: Text(
              'REGION & CURRENCY',
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.warmBrown,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.0,
              ),
            ),
          ),
        ),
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
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? AppDesignSystem.warmGold.withValues(alpha: 0.1) : Colors.transparent,
          border: Border(
            bottom: BorderSide(
              color: AppDesignSystem.warmGold.withValues(alpha: 0.05),
              width: 1,
            ),
          ),
        ),
        child: Row(
          children: [
            Text(currency.flag, style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    currency.countryName,
                    style: TextStyle(
                      fontSize: 16,
                      color: AppDesignSystem.warmBrown,
                      fontWeight:
                          isSelected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                  Text(
                    currency.displayName,
                    style: TextStyle(
                      fontSize: 12, 
                      color: AppDesignSystem.warmBrown.withValues(alpha: 0.5),
                    ),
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
                    fontWeight: FontWeight.w900,
                    color: isSelected ? AppDesignSystem.warmGold : AppDesignSystem.warmBrown,
                  ),
                ),
                Text(
                  currency.symbol,
                  style: TextStyle(
                    fontSize: 12, 
                    color: AppDesignSystem.warmBrown.withValues(alpha: 0.4),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            if (isSelected) ...[
              const SizedBox(width: 12),
              const Icon(Icons.check_circle_rounded, color: AppDesignSystem.warmGold, size: 20),
            ],
          ],
        ),
      ),
    );
  }
}
