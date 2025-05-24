import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/data/models/recommendation.dart';
import 'package:zemen/features/products/presentation/providers/recommendation_provider.dart';
import 'package:zemen/features/products/presentation/screens/product_detail_screen/product_detail_screen.dart';
import 'package:zemen/shared/widgets/custom_error_widget.dart';
import 'package:zemen/features/products/presentation/widgets/product_card.dart';

/// Screen to display personalized recommended products
class RecommendedProductsScreen extends ConsumerStatefulWidget {
  const RecommendedProductsScreen({super.key});

  @override
  ConsumerState<RecommendedProductsScreen> createState() => _RecommendedProductsScreenState();
}

class _RecommendedProductsScreenState extends ConsumerState<RecommendedProductsScreen> {
  @override
  void initState() {
    super.initState();
    // Fetch recommendations when screen loads
    Future.microtask(() => ref.read(recommendationProvider.notifier).fetchRecommendations());
  }

  @override
  Widget build(BuildContext context) {
    final recommendationState = ref.watch(recommendationProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recommended For You'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.read(recommendationProvider.notifier).refreshRecommendations();
            },
            tooltip: 'Refresh Recommendations',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(recommendationProvider.notifier).fetchRecommendations();
        },
        child: _buildRecommendationList(recommendationState, theme),
      ),
    );
  }

  Widget _buildRecommendationList(RecommendationState state, ThemeData theme) {
    if (state.isLoading && state.products.isEmpty) {
      return _buildLoadingState();
    } else if (state.error != null && state.products.isEmpty) {
      return CustomErrorWidget(
        message: state.error!,
        onRetry: () => ref.read(recommendationProvider.notifier).fetchRecommendations(),
      );
    } else if (state.products.isEmpty) {
      return _buildEmptyState();
    }

    return CustomScrollView(
      slivers: [
        // Description section with info about the recommendation engine
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              elevation: 1,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.auto_awesome, color: Colors.amber),
                        const SizedBox(width: 8),
                        Text(
                          'Personalized Recommendations',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Products selected specifically for you based on your browsing history, purchases, and preferences.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        
        // Show recommendation groups by reason
        ..._buildRecommendationGroups(state.products, theme),

        // Show loading indicator at bottom when refreshing
        if (state.isLoading)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Center(
                child: CircularProgressIndicator(),
              ),
            ),
          ),
      ],
    );
  }

  List<Widget> _buildRecommendationGroups(List<RecommendedProduct> products, ThemeData theme) {
    // Group products by recommendation reason
    final groupedProducts = <String, List<RecommendedProduct>>{};
    
    for (final product in products) {
      final reason = product.recommendationReason;
      if (!groupedProducts.containsKey(reason)) {
        groupedProducts[reason] = [];
      }
      groupedProducts[reason]!.add(product);
    }

    // Create a section for each group
    final sections = <Widget>[];

    // Sort by priority (most personalized first)
    final sortedReasons = [
      'wishlisted', 
      'purchased', 
      'categoryInterest', 
      'viewed', 
      'similar', 
      'newArrival', 
      'trending'
    ];

    // Add groups in priority order (if they exist)
    for (final reason in sortedReasons) {
      if (groupedProducts.containsKey(reason) && groupedProducts[reason]!.isNotEmpty) {
        sections.add(_buildRecommendationGroup(reason, groupedProducts[reason]!, theme));
      }
    }

    // Add any remaining groups that weren't in our priority list
    for (final entry in groupedProducts.entries) {
      if (!sortedReasons.contains(entry.key) && entry.value.isNotEmpty) {
        sections.add(_buildRecommendationGroup(entry.key, entry.value, theme));
      }
    }

    return sections;
  }

  Widget _buildRecommendationGroup(String reasonKey, List<RecommendedProduct> products, ThemeData theme) {
    // Use the first product to determine the group title
    final reasonDescription = products.first.getReasonDescription();

    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, top: 24, bottom: 8),
            child: Text(
              reasonDescription,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          SizedBox(
            height: 290,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              itemCount: products.length,
              itemBuilder: (context, index) {
                final product = products[index];
                // Create a properly formatted unique hero tag for each product
                final heroTag = 'recommendation_${reasonKey}_${product.id}';
                
                return SizedBox(
                  width: 180,
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: ProductCard(
                      id: product.id,
                      name: product.name,
                      description: product.description,
                      price: product.price,
                      imageUrl: product.imageUrl,
                      category: product.category,
                      color: product.color.isEmpty ? [] : product.color,
                      images: product.images,
                      brand: product.brand,
                      countInStock: product.countInStock,
                      rating: product.rating,
                      numReviews: product.numReviews,
                      material: product.material,
                      discount: product.discount,
                      heroTag: heroTag, // Pass the hero tag to ProductCard
                      onPress: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ProductDetailScreen(
                              productId: product.id,
                              heroTag: heroTag, // Pass the same hero tag to ProductDetailScreen
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Finding products just for you...'),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.recommend,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          const Text(
            'No recommendations available',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Browse more products to get personalized recommendations',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              ref.read(recommendationProvider.notifier).fetchRecommendations();
            },
            child: const Text('Refresh'),
          ),
        ],
      ),
    );
  }
}