import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';
import '../../../../core/design/app_design_system.dart';
import '../../../../shared/services/logger_service.dart';
import '../../../../shared/services/seller_service.dart';
import '../../../../shared/utils/image_url_resolver.dart';
import '../../../../shared/providers/navigation_providers.dart';
import '../widgets/trust_indicators.dart';

/// All Sellers Screen - displays all sellers with search and filtering
class AllSellersScreen extends ConsumerStatefulWidget {
  const AllSellersScreen({super.key});

  @override
  ConsumerState<AllSellersScreen> createState() => _AllSellersScreenState();
}

class _AllSellersScreenState extends ConsumerState<AllSellersScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<SellerItem> _allSellers = [];
  List<SellerItem> _filteredSellers = [];
  String? _selectedCategory;

  // Filter options
  bool _verifiedOnly = false;
  SortOption _sortBy = SortOption.rating;

  static final List<String> _supportedCategories =
      SellerService.supportedCategories;

  @override
  void initState() {
    super.initState();
    // Provider will be watched in build(), sellers will load automatically
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reload sellers when provider updates (e.g., when admin changes user to seller)
    _loadFromProvider();
  }

  Future<void> _loadFromProvider() async {
    // This will be called when the provider data changes
    // Watching happens in build() to trigger rebuilds automatically
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _applySearch(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredSellers = _allSellers;
      } else {
        final queryLower = query.toLowerCase();
        _filteredSellers =
            _allSellers.where((seller) {
              return seller.businessName.toLowerCase().contains(queryLower) ||
                  seller.name.toLowerCase().contains(queryLower) ||
                  (seller.businessDescription?.toLowerCase() ?? '').contains(
                    queryLower,
                  ) ||
                  seller.businessCategory.toLowerCase().contains(queryLower);
            }).toList();
      }
      _applySortAndFilter();
    });
  }

  void _applySortAndFilter() {
    setState(() {
      // Apply category filter
      var filtered = _filteredSellers;

      if (_selectedCategory != null && _selectedCategory!.isNotEmpty) {
        filtered =
            filtered
                .where(
                  (s) =>
                      SellerService.normalizeCategoryForComparison(
                        s.businessCategory,
                      ) ==
                      SellerService.normalizeCategoryForComparison(
                        _selectedCategory!,
                      ),
                )
                .toList();
      }

      // Apply verified filter
      if (_verifiedOnly) {
        filtered = filtered.where((s) => s.isVerified).toList();
      }

      // Apply sorting
      switch (_sortBy) {
        case SortOption.rating:
          filtered.sort((a, b) => b.rating.compareTo(a.rating));
          break;
        case SortOption.sales:
          filtered.sort((a, b) => b.totalSales.compareTo(a.totalSales));
          break;
        case SortOption.name:
          filtered.sort((a, b) => a.businessName.compareTo(b.businessName));
          break;
        case SortOption.newest:
          filtered.sort((a, b) {
            if (a.joinedMarketplaceAt == null) return 1;
            if (b.joinedMarketplaceAt == null) return -1;
            return b.joinedMarketplaceAt!.compareTo(a.joinedMarketplaceAt!);
          });
          break;
      }

      _filteredSellers = filtered;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Watch allSellersProvider for real-time updates
    final allSellersAsync = ref.watch(allSellersProvider);

    return allSellersAsync.when(
      loading:
          () => Scaffold(
            backgroundColor: AppDesignSystem.background,
            body: SafeArea(child: _buildLoadingState()),
          ),
      error: (error, stackTrace) {
        LoggerService.logError(
          'AllSellersScreen: Error loading sellers',
          error: error,
          stackTrace: stackTrace,
        );
        return Scaffold(
          backgroundColor: AppDesignSystem.background,
          body: SafeArea(
            child: _buildErrorState(
              error: error.toString(),
              onRetry: () => ref.refresh(allSellersProvider),
            ),
          ),
        );
      },
      data: (sellersMap) {
        // Process provider data
        _processAllSellers(sellersMap);

        return Scaffold(
          body: Stack(
            children: [
              Column(
                children: [
                  _buildAppBar(context),
                  WebLayout.isDesktopWeb(context)
                      ? WebLayout.constrain(_buildSearchAndFilters())
                      : _buildSearchAndFilters(),
                  Expanded(
                    child: CustomScrollView(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(),
                      slivers: [
                        if (_filteredSellers.isEmpty)
                          SliverFillRemaining(child: _buildEmptyState())
                        else
                          _buildSellersGrid(),
                        if (WebLayout.isDesktopWeb(context))
                          const SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.only(top: 48),
                              child: WebFooter(),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
          decoration: const BoxDecoration(
            color: Colors.transparent,
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppDesignSystem.heading, size: 20),
              onPressed: () => context.pop(),
            ),
            title: Text(
              'ELITE ARTISANS',
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.heading,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.0,
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Text(
                    '${_filteredSellers.length}',
                    style: AppDesignSystem.labelLarge.copyWith(color: AppDesignSystem.warmGold, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchAndFilters() {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: Container(
          padding: const EdgeInsets.all(16),
          color: Colors.transparent,
          child: Column(
            children: [
              // Search Bar
              Container(
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(AppDesignSystem.radius3XL),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: _applySearch,
                  style: AppDesignSystem.bodyMedium,
                  decoration: InputDecoration(
                    hintText: 'Search for heritage brands...',
                    hintStyle: AppDesignSystem.bodySmall.copyWith(color: AppDesignSystem.heading.withValues(alpha: 0.5)),
                    prefixIcon: Icon(Icons.search_rounded, color: AppDesignSystem.onSurfaceVariant, size: 20),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildCategoryFilterChip(),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: const Text('Verified Only'),
                      selected: _verifiedOnly,
                      onSelected: (val) {
                        setState(() {
                          _verifiedOnly = val;
                          _applySortAndFilter();
                        });
                      },
                      selectedColor: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                      checkmarkColor: AppDesignSystem.warmGold,
                    ),
                    const SizedBox(width: 8),
                    ActionChip(
                      avatar: Icon(Icons.sort_rounded, size: 16, color: AppDesignSystem.heading),
                      label: Text(_getSortLabel()),
                      onPressed: _showSortOptions,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Process sellers from provider data and populate local state
  void _processAllSellers(Map<String, List<SellerItem>> sellersMap) {
    final allSellers = <SellerItem>[];
    sellersMap.forEach((category, sellers) {
      allSellers.addAll(sellers);
    });

    // Remove duplicates
    final uniqueSellers = <String, SellerItem>{};
    for (var seller in allSellers) {
      uniqueSellers[seller.id] = seller;
    }

    // Only update if data changed to avoid unnecessary rebuilds
    if (_allSellers.length != uniqueSellers.length ||
        !_areSellerListsEqual(_allSellers, uniqueSellers.values.toList())) {
      setState(() {
        _allSellers = uniqueSellers.values.toList();
        _filteredSellers = _allSellers;
        _applySortAndFilter();
      });
    }
  }

  /// Check if two seller lists are equal (for optimization)
  bool _areSellerListsEqual(List<SellerItem> list1, List<SellerItem> list2) {
    if (list1.length != list2.length) return false;
    for (int i = 0; i < list1.length; i++) {
      if (list1[i].id != list2[i].id) return false;
    }
    return true;
  }

  Widget _buildCategoryFilterChip() {
    return PopupMenuButton<String?>(
      child: Chip(
        avatar: Icon(Icons.category, size: 16),
        label: Text(_selectedCategory ?? 'All Categories'),
        deleteIcon:
            _selectedCategory != null ? Icon(Icons.close, size: 16) : null,
        onDeleted:
            _selectedCategory != null
                ? () {
                  setState(() {
                    _selectedCategory = null;
                    _applySortAndFilter();
                  });
                }
                : null,
      ),
      onSelected: (category) {
        setState(() {
          _selectedCategory = category;
          _applySortAndFilter();
        });
      },
      itemBuilder:
          (context) => [
            PopupMenuItem(value: null, child: Text('All Categories')),
            ..._supportedCategories.map(
              (category) => PopupMenuItem(
                value: category,
                child: Text(_categoryLabel(category)),
              ),
            ),
          ],
    );
  }

  String _categoryLabel(String category) {
    switch (category) {
      case 'HABESHA KEMIS':
        return 'Habesha Kemis';
      case 'CHIFFON':
        return 'Chiffon';
      case 'LEATHER':
        return 'Leather';
      case 'JEWELLERY':
        return 'Jewellery';
      default:
        return category;
    }
  }

  String _getSortLabel() {
    switch (_sortBy) {
      case SortOption.rating:
        return 'Top Rated';
      case SortOption.sales:
        return 'Best Sellers';
      case SortOption.name:
        return 'A-Z';
      case SortOption.newest:
        return 'Newest';
    }
  }

  void _showSortOptions() {
    showModalBottomSheet(
      context: context,
      builder:
          (context) => Container(
            padding: EdgeInsets.all(AppDesignSystem.spaceLG),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sort By',
                  style: AppDesignSystem.titleMedium.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: AppDesignSystem.spaceMD),
                ...SortOption.values.map(
                  (option) => ListTile(
                    leading: Radio<SortOption>(
                      value: option,
                      toggleable: false,
                    ),
                    selected: _sortBy == option,
                    title: Text(_getSortOptionLabel(option)),
                    onTap: () {
                      setState(() {
                        _sortBy = option;
                        _applySortAndFilter();
                      });
                      Navigator.pop(context);
                    },
                  ),
                ),
              ],
            ),
          ),
    );
  }

  String _getSortOptionLabel(SortOption option) {
    switch (option) {
      case SortOption.rating:
        return 'Top Rated';
      case SortOption.sales:
        return 'Best Sellers';
      case SortOption.name:
        return 'Name (A-Z)';
      case SortOption.newest:
        return 'Newest First';
    }
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            color: AppDesignSystem.primary,
            strokeWidth: 2,
          ),
          SizedBox(height: AppDesignSystem.spaceMD),
          Text('Loading sellers...', style: AppDesignSystem.bodyMedium),
        ],
      ),
    );
  }

  Widget _buildErrorState({String? error, VoidCallback? onRetry}) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(AppDesignSystem.spaceLG),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: AppDesignSystem.error),
            SizedBox(height: AppDesignSystem.spaceMD),
            Text(
              'Error Loading Sellers',
              style: AppDesignSystem.titleLarge.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: AppDesignSystem.spaceSM),
            Text(
              error ?? 'An unknown error occurred',
              style: AppDesignSystem.bodyMedium.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: AppDesignSystem.spaceLG),
            FilledButton.icon(
              onPressed: onRetry,
              icon: Icon(Icons.refresh),
              label: Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(AppDesignSystem.spaceLG),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.storefront_outlined,
              size: 64,
              color: AppDesignSystem.onSurfaceVariant,
            ),
            SizedBox(height: AppDesignSystem.spaceMD),
            Text(
              'No Sellers Found',
              style: AppDesignSystem.titleLarge.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: AppDesignSystem.spaceSM),
            Text(
              _searchController.text.isNotEmpty
                  ? 'No sellers match your search criteria.\nTry adjusting your filters.'
                  : 'No sellers available at the moment.',
              style: AppDesignSystem.bodyMedium.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            if (_searchController.text.isNotEmpty ||
                _selectedCategory != null ||
                _verifiedOnly)
              Padding(
                padding: EdgeInsets.only(top: AppDesignSystem.spaceLG),
                child: TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _searchController.clear();
                      _selectedCategory = null;
                      _verifiedOnly = false;
                      _filteredSellers = _allSellers;
                      _applySortAndFilter();
                    });
                  },
                  icon: Icon(Icons.clear_all),
                  label: Text('Clear Filters'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSellersGrid() {
    final isDesktop = WebLayout.isDesktopWeb(context);
    final isTablet = AppDesignSystem.isTablet(context) && !isDesktop;

    if (isDesktop || isTablet) {
      return SliverPadding(
        padding: EdgeInsets.symmetric(
          horizontal: AppDesignSystem.getResponsivePadding(context).left,
          vertical: AppDesignSystem.spaceMD,
        ),
        sliver: SliverGrid(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isDesktop ? 3 : 2,
            crossAxisSpacing: 20,
            mainAxisSpacing: 20,
            childAspectRatio: 1.15,
          ),
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final seller = _filteredSellers[index];
              return _buildSellerCard(seller);
            },
            childCount: _filteredSellers.length,
          ),
        ),
      );
    }

    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.getResponsivePadding(context).left, vertical: AppDesignSystem.spaceMD),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final seller = _filteredSellers[index];
          return Padding(
            padding: EdgeInsets.only(bottom: AppDesignSystem.spaceMD),
            child: _buildSellerCard(seller),
          );
        }, childCount: _filteredSellers.length),
      ),
    );
  }

  Widget _buildSellerCard(SellerItem seller) {
    final sellerAvatar = seller.primaryImageUrl;
    final sellerCover = seller.businessImages.isNotEmpty ? seller.businessImages.first : sellerAvatar;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => context.pushNamed(
                  'sellerProfile',
                  pathParameters: {'id': seller.id.trim()},
                ),
                borderRadius: BorderRadius.circular(20),
                child: IntrinsicHeight(
                  child: Row(
                    children: [
                      // Image Section
                      SizedBox(
                        width: 120,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (sellerCover != null && sellerCover.isNotEmpty)
                              CachedNetworkImage(
                                imageUrl: normalizeImageUrlForDisplay(sellerCover),
                                fit: BoxFit.cover,
                                placeholder: (_, __) => Container(color: AppDesignSystem.surfaceVariant),
                                errorWidget: (_, __, ___) => Container(
                                  color: AppDesignSystem.surfaceVariant,
                                  child: Icon(Icons.storefront_rounded, color: AppDesignSystem.primary, size: 36),
                                ),
                              )
                            else
                              Container(
                                color: AppDesignSystem.surfaceVariant,
                                child: Icon(Icons.storefront_rounded, color: AppDesignSystem.primary, size: 36),
                              ),
                            Positioned(
                              left: 10,
                              bottom: 10,
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppDesignSystem.surface,
                                  border: Border.all(color: Colors.white, width: 2),
                                  boxShadow: [
                                    BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 6, offset: const Offset(0, 2)),
                                  ],
                                ),
                                child: ClipOval(
                                  child: sellerAvatar != null && sellerAvatar.isNotEmpty
                                      ? CachedNetworkImage(
                                          imageUrl: normalizeImageUrlForDisplay(sellerAvatar),
                                          fit: BoxFit.cover,
                                          errorWidget: (_, __, ___) => Icon(Icons.storefront_rounded, color: AppDesignSystem.primary, size: 20),
                                        )
                                      : Icon(Icons.storefront_rounded, color: AppDesignSystem.primary, size: 20),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Info Section
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      seller.businessName,
                                      style: AppDesignSystem.titleSmall.copyWith(fontWeight: FontWeight.w900, color: AppDesignSystem.heading),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (seller.isVerified) const SellerVerificationBadge(compact: true),
                                                                      if (seller.registrationType == 'self-registered' && seller.approvalStatus == 'pending')
                                                                        Container(
                                                                          margin: const EdgeInsets.only(left: 6),
                                                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                                          decoration: BoxDecoration(
                                                                            color: AppDesignSystem.warmGold.withValues(alpha: 0.15),
                                                                            borderRadius: BorderRadius.circular(4),
                                                                          ),
                                                                          child: Text(
                                                                            'Pending',
                                                                            style: AppDesignSystem.labelSmall.copyWith(
                                                                              color: AppDesignSystem.warmGold,
                                                                              fontWeight: FontWeight.w700,
                                                                              fontSize: 10,
                                                                            ),
                                                                          ),
                                                                        ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                seller.businessCategory.toUpperCase(),
                                style: AppDesignSystem.labelSmall.copyWith(color: AppDesignSystem.warmGold, fontWeight: FontWeight.w800, letterSpacing: 1),
                              ),
                              if (seller.businessDescription?.isNotEmpty == true) ...[
                                const SizedBox(height: 8),
                                Text(
                                  seller.businessDescription!,
                                  style: AppDesignSystem.bodySmall.copyWith(color: AppDesignSystem.heading.withValues(alpha: 0.6), height: 1.3),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                              const Spacer(),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  if (seller.totalSales > 0)
                                    Text('${seller.totalSales} sales', style: AppDesignSystem.labelSmall.copyWith(fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                                  if (seller.rating > 0)
                                    Row(
                                      children: [
                                        Icon(Icons.star_rounded, size: 14, color: AppDesignSystem.warmGold),
                                        const SizedBox(width: 4),
                                        Text(
                                          seller.rating.toStringAsFixed(1),
                                          style: AppDesignSystem.labelSmall.copyWith(fontWeight: FontWeight.w800),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum SortOption { rating, sales, name, newest }
