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
import 'package:zemen/widgets/section_bar.dart';
import 'package:zemen/screens/tabs/tabs_screen.dart'; // Added import for TabsScreen
import 'package:zemen/services/authentication/core/auth_service.dart'; // Updated import for auth service
import 'package:zemen/screens/auth/login_signup_screen.dart'; // Added import for login/signup screen

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Widget _buildBannerSlider() {
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha((0.1 * 255).toInt()),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: CarouselSlider(
              items: _bannerImages.map((url) => _buildBannerItem(url)).toList(),
              options: CarouselOptions(
                autoPlay: true,
                enlargeCenterPage: true,
                aspectRatio: 1.8,
                viewportFraction: 1.0,
                onPageChanged: (index, reason) {
                  setState(() => _currentBannerIndex = index);
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _buildBannerIndicator(),
      ],
    );
  }

  Widget _buildBannerItem(String url) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black.withAlpha((0.7 * 255).toInt())],
        ),
      ),
      child: Stack(
        children: [
          // Image with shimmer loading effect
          CachedNetworkImage(
            imageUrl: '$url?w=600&fit=crop',
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            placeholder: (context, url) => Shimmer.fromColors(
              baseColor: Colors.grey[300]!,
              highlightColor: Colors.grey[100]!,
              child: Container(color: Colors.white),
            ),
            errorWidget: (context, url, error) => const Icon(Icons.error),
          ),
          
          // Content overlay
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withAlpha((0.7 * 255).toInt())],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Summer Collection',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      shadows: [
                        Shadow(
                          color: Colors.black.withAlpha((0.5 * 255).toInt()),
                          offset: const Offset(0, 1),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Discover the latest trends',
                    style: TextStyle(
                      color: Colors.white.withAlpha((0.9 * 255).toInt()),
                      fontSize: 16,
                      shadows: [
                        Shadow(
                          color: Colors.black.withAlpha((0.5 * 255).toInt()),
                          offset: const Offset(0, 1),
                          blurRadius: 2,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => context.push('/products/featured'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text('Shop Now'),
                  ),
                ],
              ),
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
                : Colors.grey.withAlpha((0.4 * 255).toInt()),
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

    return Container(
      // Increase height to accommodate the content and prevent overflow
      height: 300,
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.zero, // Removed rounded corners
      ),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 2), // Reduced horizontal padding
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: productState.products.length,
        itemBuilder: (context, index) {
          final product = productState.products[index];
          return Material(
            type: MaterialType.transparency,
            child: Hero(
              tag: 'product-${product.id}',
              child: ProductCard(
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
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildShimmerLoading() {
    return Container(
      height: 350,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: 5,
        itemBuilder: (context, index) => Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: Container(
              width: 200,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha((0.05 * 255).toInt()),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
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
    final authState = ref.watch(authServiceProvider); // Updated to use consolidated auth service
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: isDarkMode ? darkBackgroundColor : backgroundColor,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(100),
        child: HeaderWidget(
          searchController: _searchController,
          onSearchFocus: (_) {
            // We no longer need this for mobile as we're using a search icon button
          },
        ),
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24), // Decreased from 30
          boxShadow: [
            BoxShadow(
              color: theme.colorScheme.primary.withAlpha((0.3 * 255).toInt()), // Reduced shadow opacity
              blurRadius: 6, // Reduced blur radius
              offset: const Offset(0, 2), // Smaller offset
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          tooltip: authState.isAuthenticated ? 'View Cart' : 'Login',
          backgroundColor: theme.colorScheme.primary,
          elevation: 0,
          highlightElevation: 0,
          isExtended: !authState.isAuthenticated,
          icon: Icon(
            authState.isAuthenticated ? Icons.shopping_cart : Icons.person, // Changed login icon to person
            color: Colors.white,
            size: authState.isAuthenticated ? 24 : 20, // Smaller icon for login button
          ),
          label: authState.isAuthenticated 
              ? const SizedBox.shrink() 
              : const Text('Login', style: TextStyle(color: Colors.white)),
          onPressed: () {
            if (authState.isAuthenticated) {
              // Use the static method to navigate to the cart tab (index 2)
              TabsScreen.navigateToTab(context, 2);
            } else {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const LoginSignupScreen()),
              );
            }
          },
        ),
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
    final theme = Theme.of(context);
    
    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            children: [
              Container(
                height: 24,
                width: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
          TextButton(
            onPressed: () => context.push('/products/$type'),
            style: TextButton.styleFrom(
              backgroundColor: theme.colorScheme.primaryContainer.withAlpha((0.3 * 255).toInt()),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'View All',
                  style: TextStyle(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: theme.colorScheme.primary,
                ),
              ],
            ),
          ),
        ],
      ),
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
    super.key,
  });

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