import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/services/product_service.dart';
import '../../../../../core/design/app_design_system.dart';
import '../../../../../shared/services/logger_service.dart';
import '../../../../../features/products/presentation/providers/product_provider.dart';

class TrendReport extends ConsumerStatefulWidget {
  /// Image configuration utility for trend categories
  static String _getImageForCategory(String name) {
    final n = name.toLowerCase();
    if (n.contains('habesha')) {
      return 'assets/images/habesha_kemis/weg_design/weg_design_2.jpg';
    }
    if (n.contains('chiffon')) {
      return 'assets/images/chiffon/chiffon_by_messi/chiffon_by_messi_1.jpg';
    }
    if (n.contains('leather') || n.contains('lether')) {
      return 'assets/images/leather/abyssinia_lether/abyssinia_lether_1.jpg';
    }
    return '';
  }

  /// Curated trend data configurations (Ethiopian-focused)
  static Map<String, List<Map<String, String>>> get curatedTrends => {
    'Habesha Kemis': [
        {
          'title': 'Abyssinian Weave',
          'imagePath': 'assets/images/habesha_kemis/weg_design/weg_design_2.jpg',
          'category': 'Habesha Kemis',
        },
      {
        'title': 'Ceremonial Colors',
        'imagePath':
            'assets/images/habesha_kemis/selam_design/selam_design_3.jpg',
        'category': 'Traditional',
      },
      {
        'title': 'Cultural Accessories',
        'imagePath':
            'assets/images/habesha_kemis/queens_closet/queens_closet_2.jpg',
        'category': 'Jewellery',
      },
    ],
    'Chiffon': [
      {
        'title': 'Chiffon Elegance',
        'imagePath':
            'assets/images/chiffon/chiffon_by_messi/chiffon_by_messi_1.jpg',
        'category': 'Chiffon',
      },
      {
        'title': 'Soft Drapes',
        'imagePath': 'assets/images/chiffon/lewam_chiffon/lewam_chiffon_1.jpg',
        'category': 'Chiffon Dresses',
      },
    ],
    'Leather': [
      {
        'title': 'Crafted Leather',
        'imagePath':
            'assets/images/leather/abyssinia_lether/abyssinia_lether_1.jpg',
        'category': 'Leather',
      },
    ],
  };

  /// Generate filtered trends based on brand/category name
  static List<Map<String, String>> generateTrendsForCategory(
    String brandName,
    List<dynamic> categories, {
    List<Map<String, String>>? baseTrends,
  }) {
    final brandNameLower = brandName.toLowerCase().trim();

    // Start with base trends or create from curated data
    List<Map<String, String>> workingTrends =
        baseTrends != null && baseTrends.isNotEmpty
            ? List<Map<String, String>>.from(baseTrends)
            : _buildBaseTrends(brandNameLower, categories);

    // Filter trends by brand name
    List<Map<String, String>> filteredTrends =
        workingTrends.where((trend) {
          final cat = (trend['category'] ?? '').toLowerCase();
          return cat.contains(brandNameLower) || brandNameLower.contains(cat);
        }).toList();

    // If no direct matches, try matching by categories
    if (filteredTrends.isEmpty && categories.isNotEmpty) {
      final categoryNames =
          categories
              .map((c) {
                // Safely extract name from category object
                if (c is Map) {
                  return (c['name'] ?? '').toString().toLowerCase();
                } else if (c != null && c.toString().isNotEmpty) {
                  // Try to access name property if it exists
                  try {
                    return (c as dynamic).name?.toString().toLowerCase() ?? '';
                  } catch (e) {
                    return c.toString().toLowerCase();
                  }
                }
                return '';
              })
              .where((name) => name.isNotEmpty)
              .toList();

      filteredTrends =
          workingTrends.where((trend) {
            final cat = (trend['category'] ?? '').toLowerCase();
            return categoryNames.any(
              (cn) => cn.contains(cat) || cat.contains(cn),
            );
          }).toList();
    }

    // Fallback with aliases
    if (filteredTrends.isEmpty) {
      final Map<String, List<String>> trendAliases = {
        'Habesha Kemis': ['habesha', 'habesha kemis', 'traditional'],
        'Chiffon': ['chiffon', 'chiffon dresses'],
        'Leather': ['leather', 'lether'],
      };

      String? matchedAliasKey;
      for (final entry in trendAliases.entries) {
        for (final alias in entry.value) {
          final a = alias.toLowerCase();
          if (brandNameLower.contains(a) || a.contains(brandNameLower)) {
            matchedAliasKey = entry.key;
            break;
          }
        }
        if (matchedAliasKey != null) break;
      }

      if (matchedAliasKey != null) {
        filteredTrends =
            workingTrends
                .where(
                  (t) => (t['category'] ?? '').toLowerCase().contains(
                    matchedAliasKey!.toLowerCase(),
                  ),
                )
                .toList();
      }
    }

    // Final fallback to prevent empty UI
    if (filteredTrends.isEmpty) {
      filteredTrends = List<Map<String, String>>.from(workingTrends);
    }

    return filteredTrends;
  }

  static List<Map<String, String>> _buildBaseTrends(
    String brandNameLower,
    List<dynamic> categories,
  ) {
    // Try to find curated match
    String? curatedKey;
    for (final key in curatedTrends.keys) {
      final kl = key.toLowerCase();
      if (brandNameLower.contains(kl) || kl.contains(brandNameLower)) {
        curatedKey = key;
        break;
      }
    }

    if (curatedKey != null) {
      return curatedTrends[curatedKey]!;
    }

    // Build from categories if available
    if (categories.isNotEmpty) {
      return categories
          .map((c) {
            String categoryName = '';

            // Safely extract name from category object
            if (c is Map) {
              categoryName = (c['name'] ?? '').toString();
            } else if (c != null) {
              // Try to access name property if it exists
              try {
                categoryName = (c as dynamic).name?.toString() ?? c.toString();
              } catch (e) {
                categoryName = c.toString();
              }
            }

            return {
              'title': categoryName,
              'imagePath': _getImageForCategory(categoryName),
              'category': categoryName,
            };
          })
          .toList()
          .cast<Map<String, String>>();
    }

    // Default fallback
    return [
      {
        'title': 'New Arrivals',
        'imagePath': 'assets/images/habesha_kemis/weg_design/weg_design_2.jpg',
        'category': 'Fashion',
      },
    ];
  }

  final List<Map<String, String>> trends;
  final Function(String title, String category, String imageUrl)? onTrendTap;

  const TrendReport({super.key, required this.trends, this.onTrendTap});

  @override
  ConsumerState<TrendReport> createState() => _TrendReportState();

}

class _TrendReportState extends ConsumerState<TrendReport> {
  final ProductService _productService = ProductService();
  final Map<String, Map<String, dynamic>> _remoteStats = {};
  bool _loadingRemoteStats = false;

  @override
  void initState() {
    super.initState();
    _loadRemoteStats();
  }

  @override
  void didUpdateWidget(covariant TrendReport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trends != widget.trends) {
      _loadRemoteStats();
    }
  }

  Future<void> _loadRemoteStats() async {
    if (widget.trends.isEmpty) return;
    setState(() => _loadingRemoteStats = true);

    final futures = <Future<void>>[];
    for (final t in widget.trends) {
      final category = (t['category'] ?? '').toString();
      if (category.isEmpty) continue;

      futures.add(_productService
          .fetchProductsByCategory(category, limit: 30)
          .then((products) {
        final productCount = products.length;
        double totalRating = 0.0;
        int totalReviews = 0;
        for (final p in products) {
          totalRating += p.rating ?? 0.0;
          totalReviews += p.numReviews ?? 0;
        }
        final avgRating = productCount > 0 ? totalRating / productCount : 0.0;
        _remoteStats[category.toLowerCase()] = {
          'rating': avgRating,
          'reviewCount': totalReviews,
          'productCount': productCount,
        };
      }).catchError((e) {
        // ignore and leave no remote stats for that category
      }));
    }

    await Future.wait(futures);
    if (mounted) setState(() => _loadingRemoteStats = false);
  }

  Map<String, dynamic>? _statsFor(String category) {
    if (category.isEmpty) return null;
    return _remoteStats[category.toLowerCase()];
  }

  Map<String, dynamic> _getTrendStats(List<dynamic> products, String category) {
    final categoryProducts =
        products.where((product) {
          final productCategory = product.category?.toLowerCase() ?? '';
          final productName = product.name?.toLowerCase() ?? '';
          final trendCategory = category.toLowerCase();

          return productCategory.contains(trendCategory) ||
              productName.contains(trendCategory) ||
              trendCategory.contains(productCategory);
        }).toList();

    if (categoryProducts.isEmpty) {
      return {'rating': 0.0, 'reviewCount': 0, 'productCount': 0};
    }

    double totalRating = 0.0;
    int totalReviews = 0;

    for (final product in categoryProducts) {
      totalRating += product.rating?.toDouble() ?? 0.0;
      totalReviews += (product.numReviews?.toInt() ?? 0) as int;
    }

    return {
      'rating': totalRating / categoryProducts.length,
      'reviewCount': totalReviews,
      'productCount': categoryProducts.length,
    };
  }

  @override
  Widget build(BuildContext context) {
    final productState = ref.watch(productProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = AppDesignSystem.isDesktop(context);
    final crossAxisCount = isDesktop ? 4 : (screenWidth > 800 ? 3 : 2);
    final spacing = AppDesignSystem.spaceSM;

    return Container(
      color: AppDesignSystem.surface,
      padding: EdgeInsets.symmetric(vertical: AppDesignSystem.spaceLG),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with trending indicator
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceLG),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(AppDesignSystem.spaceXS),
                  decoration: BoxDecoration(
                    color: AppDesignSystem.warning.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(
                      AppDesignSystem.radiusSM,
                    ),
                  ),
                  child: Icon(
                    Icons.trending_up,
                    size: 16,
                    color: AppDesignSystem.warning,
                  ),
                ),
                SizedBox(width: AppDesignSystem.spaceXS),
                Text(
                  'TRENDING NOW',
                  style: AppDesignSystem.labelLarge.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppDesignSystem.warning,
                    letterSpacing: 0.5,
                  ),
                ),
                const Spacer(),
                // Social proof stats
                Row(
                  children: [
                    Icon(Icons.star, size: 14, color: AppDesignSystem.warning),
                    SizedBox(width: 2),
                    Text(
                      '4.8',
                      style: AppDesignSystem.bodySmall.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppDesignSystem.onSurface,
                      ),
                    ),
                    SizedBox(width: AppDesignSystem.spaceSM),
                    Text(
                      '2.1K reviews',
                      style: AppDesignSystem.bodySmall.copyWith(
                        color: AppDesignSystem.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: AppDesignSystem.spaceSM),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceLG),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                mainAxisSpacing: spacing,
                crossAxisSpacing: spacing,
                childAspectRatio: 0.9,
              ),
              itemCount: widget.trends.length,
              itemBuilder: (context, index) {
                final trend = widget.trends[index];
                final title = trend['title'] ?? '';
                final imagePath = trend['imagePath'] ?? '';
                final category = trend['category'] ?? '';

                // Prefer remote stats fetched from server; fall back to local productState
                final remote = _statsFor(category);
                final trendStats = remote ?? _getTrendStats(
                  productState.products,
                  category,
                );

                return _buildTrendItem(
                  context,
                  title,
                  imagePath,
                  category,
                  trendStats,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendItem(
    BuildContext context,
    String title,
    String imagePath,
    String category,
    Map<String, dynamic> trendStats,
  ) {
    return GestureDetector(
      onTap: () {
        try {
          if (widget.onTrendTap != null) widget.onTrendTap!(title, category, imagePath);
        } catch (e, stack) {
          LoggerService.logError(
            'TrendReport: Error on trend tap',
            error: e,
            stackTrace: stack,
          );
        }
      },
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Builder(
                        builder: (context) {
                          if (imagePath.isEmpty) {
                            return Shimmer.fromColors(
                              baseColor: AppDesignSystem.surfaceVariant,
                              highlightColor: AppDesignSystem.outline
                                  .withValues(alpha: 0.2),
                              child: Container(
                                color: AppDesignSystem.surfaceVariant,
                              ),
                            );
                          }
                          return Image.asset(
                            imagePath,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                color: AppDesignSystem.surfaceVariant,
                                child: Icon(
                                  Icons.broken_image,
                                  color: AppDesignSystem.onSurfaceVariant,
                                  size: 40,
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                    Positioned(
                      bottom: AppDesignSystem.spaceSM,
                      right: AppDesignSystem.spaceSM,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppDesignSystem.spaceSM,
                          vertical: AppDesignSystem.spaceXS,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(
                            AppDesignSystem.radiusSM,
                          ),
                        ),
                        child: Text(
                          'NEW',
                          style: AppDesignSystem.labelSmall.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                color: AppDesignSystem.surface,
                padding: EdgeInsets.symmetric(
                  vertical: AppDesignSystem.spaceSM,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title.toUpperCase(),
                      style: AppDesignSystem.labelMedium.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: AppDesignSystem.spaceXS),
                    // Small stats row: rating and product count
                    Builder(builder: (context) {
                      final rating = (trendStats['rating'] ?? 0.0) as double;
                      final productCount = (trendStats['productCount'] ?? 0) as int;

                      if (rating <= 0.0 && productCount <= 0) {
                        return const SizedBox.shrink();
                      }

                      return Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (rating > 0.0) ...[
                            Icon(Icons.star, size: 14, color: AppDesignSystem.warning),
                            SizedBox(width: 4),
                            Text(
                              rating.toStringAsFixed(1),
                              style: AppDesignSystem.bodySmall.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppDesignSystem.onSurface,
                              ),
                            ),
                          ],
                          if (rating > 0.0 && productCount > 0)
                            SizedBox(width: AppDesignSystem.spaceSM),
                          if (productCount > 0) ...[
                            Icon(Icons.inventory_2, size: 14, color: AppDesignSystem.onSurfaceVariant),
                            SizedBox(width: 4),
                            Text(
                              '$productCount',
                              style: AppDesignSystem.bodySmall.copyWith(
                                color: AppDesignSystem.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
