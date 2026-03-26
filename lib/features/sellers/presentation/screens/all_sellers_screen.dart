import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/design/app_design_system.dart';
import '../../../../shared/services/logger_service.dart';
import '../../../../shared/services/seller_service.dart';
import '../../../../shared/utils/image_url_resolver.dart';
import '../../../../shared/providers/navigation_providers.dart';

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
          backgroundColor: AppDesignSystem.background,
          body: SafeArea(
            child: CustomScrollView(
              controller: _scrollController,
              slivers: [
                // App Bar
                SliverAppBar(
                  pinned: true,
                  backgroundColor: AppDesignSystem.surface,
                  elevation: 0,
                  shadowColor: AppDesignSystem.outline.withValues(alpha: 0.1),
                  toolbarHeight: 60.0,
                  automaticallyImplyLeading: false,
                  title: Row(
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.arrow_back_ios,
                          color: AppDesignSystem.onSurface,
                          size: 20,
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      Expanded(
                        child: Text(
                          'ALL SELLERS',
                          style: AppDesignSystem.titleLarge.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                      Text(
                        '${_filteredSellers.length} sellers',
                        style: AppDesignSystem.bodyMedium.copyWith(
                          color: AppDesignSystem.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                // Search Bar
                SliverToBoxAdapter(
                  child: Container(
                    color: AppDesignSystem.surface,
                    padding: EdgeInsets.symmetric(
                      horizontal: AppDesignSystem.spaceMD,
                      vertical: AppDesignSystem.spaceSM,
                    ),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: _applySearch,
                        decoration: InputDecoration(
                          hintText: 'Search sellers...',
                          hintStyle: AppDesignSystem.bodyMedium.copyWith(
                            color: AppDesignSystem.onSurfaceVariant,
                          ),
                          prefixIcon: Icon(
                            Icons.search,
                            color: AppDesignSystem.onSurfaceVariant,
                            size: 20,
                          ),
                          suffixIcon:
                              _searchController.text.isNotEmpty
                                  ? IconButton(
                                    icon: Icon(
                                      Icons.clear,
                                      color: AppDesignSystem.onSurfaceVariant,
                                      size: 20,
                                    ),
                                    onPressed: () {
                                      _searchController.clear();
                                      _applySearch('');
                                    },
                                  )
                                  : null,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: AppDesignSystem.spaceSM,
                            vertical: AppDesignSystem.spaceSM,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Filter Chips
                SliverToBoxAdapter(
                  child: Container(
                    color: AppDesignSystem.surface,
                    padding: EdgeInsets.symmetric(
                      horizontal: AppDesignSystem.spaceMD,
                      vertical: AppDesignSystem.spaceSM,
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          // Category Filter
                          _buildCategoryFilterChip(),
                          SizedBox(width: AppDesignSystem.spaceSM),

                          // Verified Filter
                          FilterChip(
                            label: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_verifiedOnly)
                                  Icon(
                                    Icons.verified,
                                    size: 16,
                                    color: AppDesignSystem.onPrimary,
                                  ),
                                if (_verifiedOnly) SizedBox(width: 4),
                                Text('Verified'),
                              ],
                            ),
                            selected: _verifiedOnly,
                            onSelected: (selected) {
                              setState(() {
                                _verifiedOnly = selected;
                                _applySortAndFilter();
                              });
                            },
                            selectedColor: AppDesignSystem.primary,
                            labelStyle: TextStyle(
                              color:
                                  _verifiedOnly
                                      ? AppDesignSystem.onPrimary
                                      : AppDesignSystem.onSurface,
                            ),
                          ),
                          SizedBox(width: AppDesignSystem.spaceSM),

                          // Sort Button
                          ActionChip(
                            avatar: Icon(Icons.sort, size: 16),
                            label: Text(_getSortLabel()),
                            onPressed: _showSortOptions,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Content - sellers grid
                if (_filteredSellers.isEmpty)
                  SliverFillRemaining(child: _buildEmptyState())
                else
                  _buildSellersGrid(),
              ],
            ),
          ),
        );
      },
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
    return SliverPadding(
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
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
    final sellerImage =
        seller.businessImages.isNotEmpty ? seller.businessImages.first : null;

    return Container(
      margin: EdgeInsets.only(bottom: AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
        border: Border.all(
          color: AppDesignSystem.outline.withValues(alpha: 0.1),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            try {
              context.push('/seller/${seller.id}');
            } catch (e, stack) {
              LoggerService.logError(
                'AllSellersScreen: Error navigating to seller profile',
                error: e,
                stackTrace: stack,
              );
            }
          },
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Seller Image (Left side)
                Container(
                  width: 140,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.horizontal(
                      left: Radius.circular(AppDesignSystem.radiusLG),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.horizontal(
                      left: Radius.circular(AppDesignSystem.radiusLG),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (sellerImage != null)
                          CachedNetworkImage(
                            imageUrl: normalizeImageUrlForDisplay(sellerImage),
                            fit: BoxFit.cover,
                            placeholder:
                                (context, url) => Shimmer.fromColors(
                                  baseColor: AppDesignSystem.surfaceVariant,
                                  highlightColor: AppDesignSystem.outline
                                      .withValues(alpha: 0.2),
                                  child: Container(
                                    color: AppDesignSystem.surfaceVariant,
                                  ),
                                ),
                            errorWidget:
                                (context, url, error) => Container(
                                  color: AppDesignSystem.surfaceVariant,
                                  child: Icon(
                                    Icons.storefront_outlined,
                                    color: AppDesignSystem.warmBrown,
                                    size: 40,
                                  ),
                                ),
                          )
                        else
                          Container(
                            color: AppDesignSystem.surfaceVariant,
                            child: Icon(
                              Icons.storefront_outlined,
                              color: AppDesignSystem.warmBrown,
                              size: 40,
                            ),
                          ),

                        // Verified Badge Overlay
                        if (seller.isVerified)
                          Positioned(
                            top: 10,
                            left: 10,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: AppDesignSystem.warmGold,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.verified,
                                color: Colors.white,
                                size: 14,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // Seller Info (Right side)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.all(AppDesignSystem.spaceMD),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              seller.businessCategory.toUpperCase(),
                              style: AppDesignSystem.labelSmall.copyWith(
                                color: AppDesignSystem.warmGold,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                              ),
                            ),
                            if (seller.rating > 0)
                              Row(
                                children: [
                                  const Icon(
                                    Icons.star,
                                    color: AppDesignSystem.warning,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    seller.rating.toStringAsFixed(1),
                                    style: AppDesignSystem.labelSmall.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          seller.businessName,
                          style: AppDesignSystem.titleMedium.copyWith(
                            fontWeight: FontWeight.w900,
                            color: AppDesignSystem.onSurface,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        if (seller.businessDescription != null &&
                            seller.businessDescription!.isNotEmpty)
                          Text(
                            seller.businessDescription!,
                            style: AppDesignSystem.bodySmall.copyWith(
                              color: AppDesignSystem.onSurfaceVariant,
                              height: 1.4,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        const Spacer(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${seller.totalSales}+ COMPLETED SALES',
                              style: AppDesignSystem.labelSmall.copyWith(
                                color: AppDesignSystem.warmBrown,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_ios,
                              size: 14,
                              color: AppDesignSystem.warmBrown.withValues(
                                alpha: 0.6,
                              ),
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
    );
  }
}

enum SortOption { rating, sales, name, newest }
