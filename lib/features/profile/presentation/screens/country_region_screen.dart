import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/shared/providers/currency_provider.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/design/muday_brand_tokens.dart';
import 'package:zemen/core/design/muday_glass_surface.dart';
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
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
              children: [
                _buildAppBar(context),
                Expanded(
                  child: CustomScrollView(
                    key: const PageStorageKey<String>('country-region-scroll'),
                    slivers: [
                      SliverToBoxAdapter(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 760),
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(
                                WebLayout.isDesktopWeb(context) ? 32 : 16, 16,
                                WebLayout.isDesktopWeb(context) ? 32 : 16, 8,
                              ),
                              child: _buildCurrentCurrencyCard(selectedCurrency),
                            ),
                          ),
                        ),
                      ),
                      SliverPersistentHeader(
                        pinned: true,
                        delegate: _CurrencySearchHeaderDelegate(
                          height: 82,
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 760),
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  WebLayout.isDesktopWeb(context) ? 32 : 16, 8,
                                  WebLayout.isDesktopWeb(context) ? 32 : 16, 12,
                                ),
                                child: _buildSearchField(),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (_searchController.text.isEmpty) ...[
                        SliverToBoxAdapter(
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 760),
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: WebLayout.isDesktopWeb(context) ? 32 : 16),
                                child: _buildSectionHeader('POPULAR CURRENCIES'),
                              ),
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 760),
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: WebLayout.isDesktopWeb(context) ? 32 : 16),
                                child: Column(
                                  children: supportedCurrencies
                                      .where((c) => ['USD', 'EUR', 'GBP', 'CAD'].contains(c.code))
                                      .map((currency) => _buildCurrencyTile(
                                            currency: currency,
                                            isSelected: currency.code == selectedCurrency.code,
                                            onTap: () {
                                              ref.read(currencyProvider.notifier).setCurrency(currency);
                                              context.pop();
                                            },
                                          ))
                                      .toList(),
                                ),
                              ),
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 760),
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: WebLayout.isDesktopWeb(context) ? 32 : 16),
                                child: Column(
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                      child: Divider(height: 1, color: AppDesignSystem.outline.withValues(alpha: 0.1)),
                                    ),
                                    _buildSectionHeader('ALL CURRENCIES'),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                      SliverToBoxAdapter(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 760),
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: WebLayout.isDesktopWeb(context) ? 32 : 16),
                              child: Column(
                                children: filteredCurrencies.map(
                                  (currency) => _buildCurrencyTile(
                                    currency: currency,
                                    isSelected: currency.code == selectedCurrency.code,
                                    onTap: () {
                                      ref.read(currencyProvider.notifier).setCurrency(currency);
                                      context.pop();
                                    },
                                  ),
                                ).toList(),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 40)),
                      if (WebLayout.isDesktopWeb(context))
                        const SliverToBoxAdapter(child: WebFooter()),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentCurrencyCard(Currency selectedCurrency) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? MudayBrandTokens.champagne.withValues(alpha: 0.13) : MudayBrandTokens.antiqueGold.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.20)),
          ),
          child: Row(
            children: [
              Text(selectedCurrency.flag, style: const TextStyle(fontSize: 32)),
              const SizedBox(width: 16),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(selectedCurrency.countryName, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
                  Text(selectedCurrency.displayName, style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ],
              )),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: AppDesignSystem.warmGold.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                child: Text(selectedCurrency.code, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppDesignSystem.warmGold)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Icon(Icons.info_outline, size: 14, color: AppDesignSystem.warmGold),
          const SizedBox(width: 8),
          Text('Prices will be displayed in ${selectedCurrency.symbol}', style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant, fontWeight: FontWeight.w500)),
        ]),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildSearchField() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return MudayGlassSurface(
      borderRadius: 30,
      blur: 20,
      tintOpacity: isDark ? 0.76 : 0.88,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: TextField(
        controller: _searchController,
        textInputAction: TextInputAction.search,
        style: TextStyle(color: AppDesignSystem.heading, fontWeight: FontWeight.w600, fontSize: 15),
        decoration: InputDecoration(
          hintText: 'Search currency or country',
          hintStyle: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontWeight: FontWeight.w500),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          prefixIcon: Icon(Icons.search_rounded, color: AppDesignSystem.warmGold, size: 22),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  tooltip: 'Clear search',
                  onPressed: _searchController.clear,
                  icon: Icon(Icons.close_rounded, color: Theme.of(context).colorScheme.onSurfaceVariant),
                )
              : null,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
        ),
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
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        onPressed: () => context.pop(),
        icon: Icon(
          Icons.arrow_back_ios_new_rounded,
          color: AppDesignSystem.heading,
          size: 20,
        ),
      ),
      centerTitle: true,
      title: Text(
        'REGION & CURRENCY',
        style: AppDesignSystem.titleMedium.copyWith(
          color: AppDesignSystem.heading,
          fontWeight: FontWeight.w900,
          letterSpacing: 2.0,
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
          color: isSelected ? Theme.of(context).colorScheme.primaryContainer : Colors.transparent,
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
                      color: AppDesignSystem.heading,
                      fontWeight:
                          isSelected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                  Text(
                    currency.displayName,
                    style: TextStyle(
                      fontSize: 12, 
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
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
                    color: isSelected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                Text(
                  currency.symbol,
                  style: TextStyle(
                    fontSize: 12, 
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            if (isSelected) ...[
              const SizedBox(width: 12),
              Icon(Icons.check_circle_rounded, color: Theme.of(context).colorScheme.primary, size: 20),
            ],
          ],
        ),
      ),
    );
  }
}


class _CurrencySearchHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _CurrencySearchHeaderDelegate({required this.child, required this.height});

  final Widget child;
  final double height;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.94),
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _CurrencySearchHeaderDelegate oldDelegate) =>
      oldDelegate.height != height || oldDelegate.child != child;
}
