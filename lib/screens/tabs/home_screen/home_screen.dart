import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import 'package:zemen/constants/theme.dart' show darkBackgroundColor, backgroundColor;
import 'package:zemen/providers/product_provider.dart';
import 'package:zemen/providers/theme_provider.dart';
import 'package:zemen/widgets/product_card.dart';
import 'package:zemen/widgets/header_widget.dart';
import 'package:zemen/screens/shared/product_detail_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:badges/badges.dart' as custom_badges;
import 'package:zemen/widgets/section_bar.dart';
import 'package:zemen/providers/cart_provider.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final List<String> _bannerImages = [
    'https://images.unsplash.com/photo-1567401893414-76b7b1e5a7a5',
    'https://images.unsplash.com/photo-1483985988355-763728e1935b',
    'https://images.unsplash.com/photo-1490481651871-ab68de25d43d',
  ];

  int _currentBannerIndex = 0;
  final List<String> _categories = ['All', 'Women', 'Men', 'Kids', 'Accessories'];
  String _selectedCategory = 'All';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(productProvider.notifier).fetchProducts();
    });
  }

  Widget _buildBannerSlider() {
    return Column(
      children: [
        CarouselSlider(
          items: _bannerImages.map((url) => _buildBannerItem(url)).toList(),
          options: CarouselOptions(
            autoPlay: true,
            enlargeCenterPage: true,
            aspectRatio: 2.0,
            viewportFraction: 1.0,
            onPageChanged: (index, reason) {
              setState(() => _currentBannerIndex = index);
            },
          ),
        ),
        const SizedBox(height: 8),
        _buildBannerIndicator(),
      ],
    );
  }

  Widget _buildBannerItem(String url) {
    return Container(
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: CachedNetworkImage(
              imageUrl: url,
              placeholder: (context, url) => Shimmer.fromColors(
                baseColor: Colors.grey[300]!,
                highlightColor: Colors.grey[100]!,
                child: Container(
                  width: double.infinity,
                  height: 200,
                  color: Colors.white,
                ),
              ),
              errorWidget: (context, url, error) => Icon(Icons.error),
              fit: BoxFit.cover,
              width: double.infinity,
              height: 200,
            ),
          ),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withOpacity(0.7),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 20,
            bottom: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Summer Collection",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: () {},
                  child: Text("Shop Now"),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBannerIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: _bannerImages.asMap().entries.map((entry) {
        return AnimatedContainer(
          duration: Duration(milliseconds: 200),
          width: 8,
          height: 8,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _currentBannerIndex == entry.key
                ? Colors.blue
                : Colors.grey.withOpacity(0.4),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCategoryChips() {
    return SectionBar(
      categories: _categories,
      selectedCategory: _selectedCategory,
      onCategorySelected: (category) {
        setState(() {
          _selectedCategory = category;
        });
      },
    );
  }

  Widget _buildProductList(productState) {
    if (productState.isLoading) return _buildShimmerLoading();
    if (productState.error != null) return _buildErrorState(productState.error!);
    if (productState.products.isEmpty) return _buildEmptyState();

    return SizedBox(
      height: 260,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: productState.products.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final product = productState.products[index];
          return ProductCard(
            id: product.id,
            name: product.name,
            description: product.description,
            price: product.price,
            imageUrl: product.images.isNotEmpty ? product.images[0] : '',
            category: product.category,
            color: product.color,
            images: product.images,
            brand: product.brand,
            countInStock: product.countInStock,
            rating: product.rating,
            numReviews: product.numReviews,
            material: product.material,
            onPress: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ProductDetailScreen(productId: product.id),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildShimmerLoading() {
    return SizedBox(
      height: 260,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: 5,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) => Shimmer.fromColors(
          baseColor: Colors.grey[300]!,
          highlightColor: Colors.grey[100]!,
          child: Container(
            width: 180,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.red),
          const SizedBox(height: 16),
          Text('Error: $error', style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => ref.read(productProvider.notifier).fetchProducts(),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 48, color: Colors.grey),
          SizedBox(height: 16),
          Text('No products found', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = ref.watch(themeProvider);
    final productState = ref.watch(productProvider);
    final cartState = ref.watch(cartProvider); // Watch cartProvider to get the cart state

    return Scaffold(
      backgroundColor: isDarkMode ? darkBackgroundColor : backgroundColor,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(100),
        child: HeaderWidget(
          onSearchFocus: (isFocused) {
            if (isFocused) {
              Navigator.pushNamed(context, '/search');
            }
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'View Cart',
        backgroundColor: Colors.blue,
        child: cartState.itemCount > 0
            ? custom_badges.Badge(
                badgeContent: Text(
                  cartState.itemCount.toString(), // Dynamically display the cart item count
                  style: TextStyle(color: Colors.white),
                ),
                child: Icon(Icons.shopping_cart, color: Colors.white),
              )
            : Icon(Icons.shopping_cart, color: Colors.white),
        onPressed: () => context.push('/cart'),
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.read(productProvider.notifier).fetchProducts(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildBannerSlider(),
              _buildCategoryChips(),
              _buildSectionHeader(context, 'Featured Products', 'featured'),
              _buildProductList(productState),
              const SizedBox(height: 20),

              _buildSectionHeader(context, 'Recommended for You', 'recommended'),
              _buildProductList(productState),
              const SizedBox(height: 20),

              _buildSectionHeader(context, 'Trending Now', 'trending'),
              _buildProductList(productState),
              const SizedBox(height: 20),

              _buildSectionHeader(context, 'New Arrivals', 'new-arrivals'),
              _buildProductList(productState),
              const SizedBox(height: 20),

              _buildSectionHeader(context, 'Flash Sales', 'flash-sales'),
              _buildProductList(productState),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title, String type) {
    return SectionHeader(
      title: title,
      actionText: 'See All',
      onActionPressed: () => context.push('/products/$type'),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionText;
  final VoidCallback? onActionPressed;

  const SectionHeader({
    required this.title,
    this.actionText,
    this.onActionPressed,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).brightness == Brightness.dark 
                  ? Colors.white 
                  : Colors.black,
            ),
          ),
          if (actionText != null)
            TextButton.icon(
              icon: Icon(Icons.arrow_forward, size: 18),
              label: Text(actionText!),
              style: TextButton.styleFrom(
                foregroundColor: Colors.blue,
              ),
              onPressed: onActionPressed,
            ),
        ],
      ),
    );
  }
}