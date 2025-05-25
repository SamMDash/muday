import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/features/products/presentation/providers/recently_viewed_provider.dart';
import 'package:zemen/features/products/presentation/providers/recommendation_provider.dart';
import 'package:zemen/shared/widgets/skeleton_loading.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import 'package:logger/logger.dart';
import 'package:zemen/features/checkout/presentation/screens/payment_method_screen.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:share_plus/share_plus.dart';
import 'package:zemen/features/home/presentation/widgets/cards/fashion_product_card.dart';
import 'package:zemen/features/products/presentation/screens/product_detail_screen/product_detail_info_section.dart';
import 'package:zemen/features/products/presentation/widgets/reviews/reviews_section.dart';
import 'package:zemen/app/theme/utils/color_utils.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  final String productId;
  final String? heroTag;

  const ProductDetailScreen({
    super.key, 
    required this.productId,
    this.heroTag,
  });

  @override
  ConsumerState<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> with SingleTickerProviderStateMixin {
  final ProductService _productService = ProductService();
  final ScrollController _scrollController = ScrollController();
  late TabController _tabController;
  int _currentImageIndex = 0;
  int selectedColorIndex = 0;
  int quantity = 1;
  late Future<Product> _productFuture;
  late Future<List<Product>> _relatedProductsFuture = Future.value([]);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _productFuture = _fetchProductDetails();
    _initRelatedProducts();
    
    // Add to recently viewed and record view for recommendations when product details load
    _productFuture.then((product) {
      // Add to recently viewed products
      ref.read(recentlyViewedProvider.notifier).addProduct(product);
      
      // Record product view for recommendation engine if user is logged in
      final authState = ref.read(authServiceProvider);
      if (authState.isAuthenticated) {
        ref.read(recommendationProvider.notifier).recordProductView(product.id);
      }
    });
  }
  
  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initRelatedProducts() async {
    var logger = Logger();
    try {
      final product = await _productFuture;
      if (mounted) {
        setState(() {
          _relatedProductsFuture = _fetchRelatedProducts(product.category);
        });
      }
    } catch (e) {
      logger.e('Error initializing related products: $e');
    }
  }

  Future<Product> _fetchProductDetails() async {
    return await _productService.fetchProductById(widget.productId);
  }

  Future<List<Product>> _fetchRelatedProducts(String category) async {
    // Fetch products in the same category, excluding the current product
    final products = await _productService.fetchProductsByCategory(category);
    return products.where((p) => p.id != widget.productId).toList();
  }

  void _shareProduct(Product product) {
    final message = """
Check out this amazing product!
${product.name}
Price: \$${product.price.toStringAsFixed(2)}
${product.description.length > 100 ? '${product.description.substring(0, 100)}...' : product.description}
""";
    Share.share(message);
  }

  void _openImageGallery(List<String> images, int initialIndex) {
    Navigator.push(
      context, 
      MaterialPageRoute(
        builder: (context) => _FullScreenGallery(
          images: images,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 1024;
    final isTablet = screenWidth > 768 && screenWidth <= 1024;

    return Scaffold(
      body: Padding(
        padding: isDesktop ? const EdgeInsets.all(40.0) : EdgeInsets.zero, // Added padding only for large screens
        child: FutureBuilder<Product>(
          future: _productFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return SkeletonLoading.productDetail(context);
            } else if (snapshot.hasError) {
              return _buildErrorDisplay(snapshot.error.toString());
            } else if (!snapshot.hasData) {
              return const Center(child: Text('Product not found'));
            }

            final product = snapshot.data!;

            return isDesktop
                ? _buildDesktopLayout(context, product)
                : _buildMobileTabletLayout(context, product, isTablet);
          },
        ),
      ),
      bottomNavigationBar: FutureBuilder<Product>(
        future: _productFuture,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const SizedBox.shrink();
          final product = snapshot.data!;
          return _buildBottomActionBar(context, Theme.of(context).colorScheme, product);
        },
      ),
    );
  }

  Widget _buildDesktopLayout(BuildContext context, Product product) {
    return SingleChildScrollView(
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left Column: Image Carousel
              Expanded(
                flex: 2,
                child: _buildImageCarousel(product),
              ),

              // Right Column: Product Details - Using the new component
              Expanded(
                flex: 3,
                child: ProductDetailRightSection(
                  product: product,
                  createCartItemCallback: _createCartItem,
                  shareProductCallback: _shareProduct,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // "You May Also Like" section
          _buildRelatedProductsSection(Theme.of(context)),
        ],
      ),
    );
  }

  Widget _buildMobileTabletLayout(BuildContext context, Product product, bool isTablet) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth <= 768;

    if (isSmallScreen) {
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildImageCarousel(product),
            const SizedBox(height: 16),
            ProductDetailRightSection(
              product: product,
              createCartItemCallback: _createCartItem,
              shareProductCallback: _shareProduct,
            ),
            const SizedBox(height: 24),
            _buildRelatedProductsSection(Theme.of(context)),
          ],
        ),
      );
    }

    return NestedScrollView(
      controller: _scrollController,
      headerSliverBuilder: (context, innerBoxIsScrolled) {
        return [
          SliverAppBar(
            expandedHeight: isTablet ? 400.0 : 300.0,
            floating: false,
            pinned: true,
            stretch: true,
            elevation: 0,
            actions: [
              IconButton(
                icon: const Icon(Icons.share_outlined),
                onPressed: () => _shareProduct(product),
                tooltip: 'Share this product',
              ),
              Consumer(
                builder: (context, ref, child) {
                  final wishlistState = ref.watch(wishlistProvider);
                  final wishlistNotifier = ref.read(wishlistProvider.notifier);
                  final isInWishlist = wishlistState.isInWishlist(product.id);

                  return IconButton(
                    icon: Icon(
                      isInWishlist ? Icons.favorite : Icons.favorite_border,
                      color: isInWishlist ? Colors.red : null,
                    ),
                    onPressed: () {
                      if (isInWishlist) {
                        wishlistNotifier.removeFromWishlist(product.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Removed from wishlist')),
                        );
                      } else {
                        wishlistNotifier.addToWishlist(
                          _createCartItem(product, quantity),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Added to wishlist')),
                        );
                      }
                    },
                    tooltip: isInWishlist ? 'Remove from wishlist' : 'Add to wishlist',
                  );
                },
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: _buildImageCarousel(product),
            ),
          ),
          SliverPersistentHeader(
            delegate: _SliverAppBarDelegate(
              TabBar(
                controller: _tabController,
                labelColor: Theme.of(context).colorScheme.primary,
                unselectedLabelColor: Theme.of(context).colorScheme.onSurface.withAlpha(179),
                indicatorColor: Theme.of(context).colorScheme.primary,
                tabs: const [
                  Tab(text: 'Details'),
                  Tab(text: 'Specifications'),
                  Tab(text: 'Reviews'),
                ],
              ),
            ),
            pinned: true,
          ),
        ];
      },
      body: Column(
        children: [
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildDetailsTab(product, Theme.of(context), MediaQuery.of(context)),
                _buildSpecificationsTab(product, Theme.of(context)),
                _buildReviewsTab(product, Theme.of(context)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _buildRelatedProductsSection(Theme.of(context)),
        ],
      ),
    );
  }

  Widget _buildErrorDisplay(String error) {
    return Scaffold(
      appBar: AppBar(title: const Text('Product Details')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 60),
            const SizedBox(height: 16),
            Text(
              'Error loading product details',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(error, style: TextStyle(color: Colors.red[700])),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _productFuture = _fetchProductDetails();
                  _initRelatedProducts();
                });
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildImageCarousel(Product product) {
    final imageHeight = MediaQuery.of(context).size.width > 768 ? 700.0 : 500.0; // Increased image height
    
    return Stack(
      children: [
        // Main carousel
        CarouselSlider.builder(
          itemCount: product.images.length,
          options: CarouselOptions(
            height: imageHeight,
            autoPlay: product.images.length > 1,
            autoPlayInterval: const Duration(seconds: 4),
            viewportFraction: 1,
            onPageChanged: (index, reason) {
              setState(() {
                _currentImageIndex = index;
              });
            },
            enlargeCenterPage: true,
          ),
          itemBuilder: (context, index, realIndex) {
            // Use Hero animation if heroTag is provided
            Widget imageWidget = GestureDetector(
              onTap: () => _openImageGallery(product.images, index),
              child: CachedNetworkImage(
                imageUrl: product.images[index],
                fit: BoxFit.contain,
                placeholder: (context, url) => Shimmer.fromColors(
                  baseColor: Colors.grey[300]!,
                  highlightColor: Colors.grey[100]!,
                  child: Container(color: Colors.white),
                ),
                errorWidget: (context, url, error) => Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, color: Colors.grey.shade400),
                    const SizedBox(height: 4),
                    Text(
                      'Image not available',
                      style: TextStyle(color: Colors.grey.shade500),
                    ),
                  ],
                ),
              ),
            );
            
            if (widget.heroTag != null && index == 0) {
              imageWidget = Hero(
                tag: widget.heroTag!,
                child: imageWidget,
              );
            }

            return imageWidget;
          },
        ),
        
        // Carousel indicators
        if (product.images.length > 1)
          Positioned(
            bottom: 20,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: product.images.asMap().entries.map((entry) {
                return GestureDetector(
                  onTap: () {/* Add functionality to navigate to specific image */},
                  child: Container(
                    width: _currentImageIndex == entry.key ? 24 : 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: _currentImageIndex == entry.key
                          ? Theme.of(context).primaryColor
                          : Colors.white.withAlpha(127),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          
        // Small thumbnail preview selector
        Positioned(
          bottom: 16,
          right: 16,
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.black.withAlpha(127),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Text(
                  '${_currentImageIndex + 1}/${product.images.length}',
                  style: const TextStyle(color: Colors.white),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.photo_library, color: Colors.white, size: 16),
              ],
            ),
          ),
        ),
        
        // Gradient overlay for better readability of app bar elements
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.center,
                colors: [
                  Colors.black.withAlpha(127),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildThumbnailGallery(List<String> images) {
    return SizedBox(
      height: 80,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: images.length,
        itemBuilder: (context, index) {
          return GestureDetector(
            onTap: () {
              setState(() {
                _currentImageIndex = index;
              });
            },
            child: Container(
              width: 80,
              height: 80,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                border: Border.all(
                  color: _currentImageIndex == index
                      ? Theme.of(context).primaryColor
                      : Colors.grey.shade300,
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: CachedNetworkImage(
                  imageUrl: images[index],
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Shimmer.fromColors(
                    baseColor: Colors.grey[300]!,
                    highlightColor: Colors.grey[100]!,
                    child: Container(color: Colors.white),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDetailsTab(Product product, ThemeData theme, MediaQueryData mediaQuery) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Thumbnail gallery
          if (product.images.length > 1)
            _buildThumbnailGallery(product.images),
            
          const SizedBox(height: 16),
          
          // Use components from ProductDetailRightSection
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('About this product', theme),
              const SizedBox(height: 12),
              Text(
                product.description,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurface.withAlpha(204),
                  height: 1.5,
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Color options if available
              if (product.color.isNotEmpty) ...[
                _buildSectionTitle('Color', theme),
                const SizedBox(height: 12),
                SizedBox(
                  height: 50,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: product.color.length,
                    itemBuilder: (context, index) {
                      final colorName = product.color[index];
                      final color = ColorUtils.mapColorNameToColor(colorName);
                      
                      return Container(
                        width: 40,
                        height: 40,
                        margin: const EdgeInsets.only(right: 16),
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(26),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSpecificationsTab(Product product, ThemeData theme) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: theme.colorScheme.outline.withAlpha(51)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Product Specifications',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                _buildSpecificationRow('Brand', product.brand, theme),
                _buildSpecificationRow('Material', product.material, theme),
                _buildSpecificationRow('Product ID', product.id, theme),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 16),
                
                // Additional specifications
                if (product.specifications.isNotEmpty) ...[
                  for (String spec in product.specifications) 
                    _buildSpecificationItem(spec, theme),
                ] else ...[
                  Center(
                    child: Text(
                      'No additional specifications available',
                      style: TextStyle(
                        color: theme.colorScheme.onSurface.withAlpha(153),
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
  
  Widget _buildSpecificationRow(String label, String value, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                color: theme.colorScheme.onSurface.withAlpha(179),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildSpecificationItem(String spec, ThemeData theme) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withAlpha(77),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            Icons.check_circle_outline,
            color: theme.colorScheme.primary,
            size: 18,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(spec),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewsTab(Product product, ThemeData theme) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Reviews rating summary
        _buildRatingSummary(product, theme),
        
        const SizedBox(height: 20),
        
        // Customer reviews list
        ReviewsSection(productId: product.id),
      ],
    );
  }
  
  Widget _buildRatingSummary(Product product, ThemeData theme) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: theme.colorScheme.outline.withAlpha(51)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      product.rating.toString(),
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const SizedBox(height: 4),
                    Text(
                      '${product.numReviews} reviews',
                      style: TextStyle(
                        color: theme.colorScheme.onSurface.withAlpha(153),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: Column(
                    children: [
                      _buildRatingBar(theme, 5, 0.7),
                      _buildRatingBar(theme, 4, 0.2),
                      _buildRatingBar(theme, 3, 0.05),
                      _buildRatingBar(theme, 2, 0.03),
                      _buildRatingBar(theme, 1, 0.02),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildRatingBar(ThemeData theme, int stars, double percentage) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text('$stars', style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 4),
          const Icon(Icons.star, color: Colors.amber, size: 12),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: percentage,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
                minHeight: 8,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${(percentage * 100).toInt()}%',
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildRelatedProductsSection(ThemeData theme) {
    return FutureBuilder<List<Product>>(
      future: _relatedProductsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SkeletonLoading.productGrid(
            crossAxisCount: 4,
            itemCount: 8,
            aspectRatio: 0.7,
          );
        } else if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }

        // Determine grid layout based on screen width
        final screenWidth = MediaQuery.of(context).size.width;
        final isDesktop = screenWidth > 1024;
        final isTablet = screenWidth > 768 && screenWidth <= 1024;
        
        // Set cross axis count based on screen size
        int crossAxisCount;
        if (isDesktop) {
          crossAxisCount = 4; // 4 cards per row on large screens
        } else if (isTablet) {
          crossAxisCount = 3; // 3 cards per row on tablets
        } else {
          crossAxisCount = 2; // 2 cards per row on phones
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 16.0),
              child: _buildSectionTitle('You May Also Like', theme),
            ),
            GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              shrinkWrap: true, // Important for nested ScrollViews
              physics: const NeverScrollableScrollPhysics(), // Disable scrolling within the GridView
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                childAspectRatio: 0.7, // Adjust for card proportions
                crossAxisSpacing: 16.0,
                mainAxisSpacing: 16.0,
              ),
              itemCount: snapshot.data!.length,
              itemBuilder: (context, index) {
                final product = snapshot.data![index];
                final String heroTag = 'related_product_${product.id}_$index';
                
                return FashionProductCard(
                  name: product.name,
                  price: product.price,
                  imageUrl: product.images.isNotEmpty ? product.images.first : product.imageUrl,
                  discount: product.discount ?? 0,
                  isNew: false, // You can set this based on your business logic
                  isWishlisted: ref.read(wishlistProvider).isInWishlist(product.id),
                  colors: product.color,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ProductDetailScreen(
                          productId: product.id,
                          heroTag: heroTag,
                        ),
                      ),
                    );
                  },
                  onFavorite: () {
                    final wishlistNotifier = ref.read(wishlistProvider.notifier);
                    final isInWishlist = ref.read(wishlistProvider).isInWishlist(product.id);
                    
                    if (isInWishlist) {
                      wishlistNotifier.removeFromWishlist(product.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Removed from wishlist')),
                      );
                    } else {
                      wishlistNotifier.addToWishlist(_createCartItem(product, 1));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Added to wishlist')),
                      );
                    }
                  },
                  onAddToCart: () {
                    final cartItem = _createCartItem(product, 1);
                    ref.read(cartProviderNotifier.notifier).addToCart(cartItem);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Added to cart')),
                    );
                  },
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildSectionTitle(String title, ThemeData theme) {
    return Text(
      title,
      style: theme.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildBottomActionBar(BuildContext context, ColorScheme colorScheme, Product product) {
    // Only show bottom action bar on mobile layout
    if (MediaQuery.of(context).size.width > 1024) {
      return const SizedBox.shrink();
    }
    
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(26),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: colorScheme.primary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                icon: const Icon(Icons.shopping_cart),
                label: const Text('Add to Cart'),
                onPressed: product.countInStock > 0 
                  ? () {
                      final cartItem = _createCartItem(product, quantity);
                      ref.read(cartProviderNotifier.notifier).addToCart(cartItem);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Added to cart')),
                      );
                    } 
                  : null,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: colorScheme.secondary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                icon: const Icon(Icons.flash_on),
                label: const Text('Buy Now'),
                onPressed: product.countInStock > 0
                  ? () {
                      // Create the cart item
                      final item = _createCartItem(product, quantity);
                      
                      // Add to cart
                      ref.read(cartProviderNotifier.notifier).addToCart(item);
                      
                      // Navigate directly to payment screen
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PaymentMethodScreen(
                            amount: product.price * quantity,
                            directCheckout: true,
                          ),
                        ),
                      );
                    }
                  : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  CartItem _createCartItem(Product product, int quantity) {
    return CartItem(
      id: product.id,
      productId: product.id,
      name: product.name,
      price: product.price,
      quantity: quantity,
      imageUrl: product.imageUrl,
      description: product.description,
      category: product.category,
      color: product.color,
      images: product.images,
      brand: product.brand,
      countInStock: product.countInStock,
      numReviews: product.numReviews,
      rating: product.rating,
      material: product.material,
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;

  _SliverAppBarDelegate(this.tabBar);

  @override
  Widget build(
    BuildContext context, 
    double shrinkOffset, 
    bool overlapsContent,
  ) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: tabBar,
    );
  }

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return false;
  }
}

class _FullScreenGallery extends StatefulWidget {
  final List<String> images;
  final int initialIndex;

  const _FullScreenGallery({
    required this.images,
    required this.initialIndex,
  });

  @override
  State<_FullScreenGallery> createState() => _FullScreenGalleryState();
}

class _FullScreenGalleryState extends State<_FullScreenGallery> {
  late int _currentIndex;
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          'Image ${_currentIndex + 1} of ${widget.images.length}',
          style: const TextStyle(color: Colors.white),
        ),
      ),
      body: Stack(
        children: [
          PhotoViewGallery.builder(
            scrollPhysics: const BouncingScrollPhysics(),
            builder: (BuildContext context, int index) {
              return PhotoViewGalleryPageOptions(
                imageProvider: NetworkImage(widget.images[index]),
                initialScale: PhotoViewComputedScale.contained,
                minScale: PhotoViewComputedScale.contained * 0.8,
                maxScale: PhotoViewComputedScale.covered * 2,
                heroAttributes: PhotoViewHeroAttributes(tag: 'gallery_${widget.images[index]}'),
              );
            },
            itemCount: widget.images.length,
            pageController: _pageController,
            onPageChanged: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
          ),
          Positioned(
            bottom: 20,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: widget.images.asMap().entries.map((entry) {
                  return GestureDetector(
                    onTap: () {
                      _pageController.animateToPage(
                        entry.key,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    },
                    child: Container(
                      width: _currentIndex == entry.key ? 12 : 8,
                      height: 8,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: _currentIndex == entry.key
                            ? Colors.white
                            : Colors.white.withAlpha(102),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}