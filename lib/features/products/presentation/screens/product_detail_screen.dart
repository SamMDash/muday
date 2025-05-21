import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/products/services/review_service.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/features/products/presentation/providers/recently_viewed_provider.dart';
import 'package:zemen/features/products/presentation/providers/recommendation_provider.dart';
import 'package:zemen/features/products/presentation/widgets/reviews/reviews_section.dart';
import 'package:zemen/shared/widgets/skeleton_loading.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import 'package:logger/logger.dart';
import 'package:zemen/features/checkout/presentation/screens/payment_method_screen.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:zemen/shared/widgets/expandable_text.dart';
import 'package:zemen/features/products/presentation/widgets/product_card.dart';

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

  void _postReview(BuildContext context, String reviewText, int rating) async {
    // Use Riverpod to check authentication state
    final authState = ref.read(authServiceProvider);
    final isLoggedIn = authState.isAuthenticated;
    final token = authState.token;
    
    // Check if user is logged in
    if (!isLoggedIn || token == null || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You need to log in to post a review.')),
      );
      return;
    }

    try {
      // Get a review service instance
      final reviewService = await ReviewService.create();
      
      // Submit the review with title derived from the first line of the comment
      final title = reviewText.split('\n').first;
      final comment = reviewText;
      
      await reviewService.submitReview(
        productId: widget.productId, 
        title: title, 
        comment: comment, 
        rating: rating.toDouble(),
        token: token,
      );
      
      // Refresh the product details to show the new review
      if (mounted) {
        setState(() {
          _productFuture = _fetchProductDetails();
        });
      }
      
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Review posted successfully!')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error submitting review: $e')),
        );
      }
    }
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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final mediaQuery = MediaQuery.of(context);

    return Scaffold(
      body: FutureBuilder<Product>(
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
          
          return NestedScrollView(
            controller: _scrollController,
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverAppBar(
                  expandedHeight: 300.0,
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
                SliverToBoxAdapter(
                  child: _buildProductHeader(product, theme),
                ),
                SliverPersistentHeader(
                  delegate: _SliverAppBarDelegate(
                    TabBar(
                      controller: _tabController,
                      labelColor: theme.colorScheme.primary,
                      unselectedLabelColor: theme.colorScheme.onSurface.withAlpha(179),
                      indicatorColor: theme.colorScheme.primary,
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
            body: TabBarView(
              controller: _tabController,
              children: [
                // Details Tab
                _buildDetailsTab(product, theme, mediaQuery),
                
                // Specifications Tab
                _buildSpecificationsTab(product, theme),
                
                // Reviews Tab
                _buildReviewsTab(product, theme),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: FutureBuilder<Product>(
        future: _productFuture,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const SizedBox.shrink();
          final product = snapshot.data!;
          return _buildBottomActionBar(context, colorScheme, product);
        },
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
    final imageHeight = MediaQuery.of(context).size.width > 768 ? 500.0 : 300.0;
    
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

  Widget _buildProductHeader(Product product, ThemeData theme) {
    final bool hasDiscount = product.discount != null && product.discount! > 0;
    
    return Container(
      color: theme.scaffoldBackgroundColor,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.primaryColor,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  product.category.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                product.brand.toUpperCase(),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            product.name,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              RatingBar.builder(
                initialRating: product.rating,
                minRating: 0,
                direction: Axis.horizontal,
                allowHalfRating: true,
                itemCount: 5,
                ignoreGestures: true,
                itemSize: 20,
                itemBuilder: (context, _) => const Icon(
                  Icons.star,
                  color: Colors.amber,
                ),
                onRatingUpdate: (rating) {},
              ),
              const SizedBox(width: 8),
              Text(
                '(${product.reviewsCount} reviews)',
                style: TextStyle(
                  color: theme.colorScheme.onSurface.withAlpha(153),
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              if (hasDiscount) ...[
                Text(
                  '\$${_calculateOriginalPrice(product.price, product.discount!).toStringAsFixed(2)}',
                  style: TextStyle(
                    decoration: TextDecoration.lineThrough,
                    color: theme.colorScheme.onSurface.withAlpha(153),
                    fontSize: 16,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Text(
                '\$${product.price.toStringAsFixed(2)}',
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (hasDiscount) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.red.shade100,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${product.discount!.toStringAsFixed(0)}% OFF',
                    style: TextStyle(
                      color: Colors.red.shade800,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: product.countInStock > 0
                      ? Colors.green.shade100
                      : Colors.red.shade100,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  product.countInStock > 0 
                      ? '${product.stock} in stock'
                      : 'Out of stock',
                  style: TextStyle(
                    color: product.countInStock > 0 
                        ? Colors.green.shade800 
                        : Colors.red.shade800,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ],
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
          
          // Description section
          _buildSectionTitle('About this product', theme),
          const SizedBox(height: 12),
          ExpandableText(
            product.description,
            maxLines: 5,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurface.withAlpha(204),
              height: 1.5,
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Color and quantity selection
          _buildProductActions(product, theme),
          
          const SizedBox(height: 24),
          
          // Delivery and returns info
          _buildDeliveryInfo(theme),
          
          const SizedBox(height: 24),
          
          // Related products
          _buildRelatedProductsSection(theme),
        ],
      ),
    );
  }

  Widget _buildProductActions(Product product, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Color options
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
                final color = _mapColorNameToColor(colorName);
                final isSelected = index == selectedColorIndex;
                
                return GestureDetector(
                  onTap: () => setState(() {
                    selectedColorIndex = index;
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.only(right: 16),
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? theme.colorScheme.primary : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: Container(
                      width: 40,
                      height: 40,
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
                      child: isSelected
                        ? Icon(
                            Icons.check,
                            color: _isLightColor(color) ? Colors.black : Colors.white,
                            size: 24,
                          )
                        : null,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
        ],
        
        // Quantity selector
        _buildSectionTitle('Quantity', theme),
        const SizedBox(height: 12),
        Row(
          children: [
            _buildQuantityButton(
              icon: Icons.remove,
              onPressed: quantity > 1
                ? () => setState(() {
                    quantity -= 1;
                  })
                : null,
              theme: theme,
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: theme.colorScheme.outline.withAlpha(51)),
              ),
              child: Text(
                quantity.toString(),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            _buildQuantityButton(
              icon: Icons.add,
              onPressed: quantity < product.countInStock
                ? () => setState(() {
                    quantity += 1;
                  })
                : null,
              theme: theme,
            ),
            const SizedBox(width: 16),
            Text(
              '${product.countInStock} available',
              style: TextStyle(
                color: theme.colorScheme.onSurface.withAlpha(153),
                fontSize: 14,
              ),
            ),
          ],
        ),
      ],
    );
  }
  
  Widget _buildQuantityButton({
    required IconData icon,
    required VoidCallback? onPressed,
    required ThemeData theme,
  }) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: onPressed != null
            ? theme.colorScheme.primary
            : theme.colorScheme.surfaceContainerHighest.withAlpha(77),
        boxShadow: onPressed != null
            ? [
                BoxShadow(
                  color: theme.colorScheme.primary.withAlpha(77),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: IconButton(
        icon: Icon(icon),
        onPressed: onPressed,
        color: onPressed != null 
            ? Colors.white 
            : theme.colorScheme.onSurface.withAlpha(97),
        iconSize: 20,
        constraints: const BoxConstraints(
          minHeight: 40,
          minWidth: 40,
        ),
        padding: EdgeInsets.zero,
      ),
    );
  }

  Widget _buildDeliveryInfo(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outline.withAlpha(51)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Shipping & Returns', theme),
          const SizedBox(height: 12),
          _buildInfoRow(
            icon: Icons.local_shipping_outlined,
            title: 'Free Shipping',
            subtitle: 'For orders over \$50',
            theme: theme,
          ),
          const Divider(),
          _buildInfoRow(
            icon: Icons.access_time,
            title: 'Estimated Delivery',
            subtitle: '3-5 business days',
            theme: theme,
          ),
          const Divider(),
          _buildInfoRow(
            icon: Icons.replay_outlined,
            title: 'Free Returns',
            subtitle: 'Within 30 days',
            theme: theme,
          ),
        ],
      ),
    );
  }
  
  Widget _buildInfoRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required ThemeData theme,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withAlpha(26),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: theme.colorScheme.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: theme.colorScheme.onSurface.withAlpha(153),
                  ),
                ),
              ],
            ),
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
        
        // Write review button
        ElevatedButton.icon(
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (context) => _ReviewBottomSheet(
                onSubmit: (reviewText, rating) {
                  Navigator.pop(context);
                  _postReview(context, reviewText, rating);
                },
              ),
            );
          },
          icon: const Icon(Icons.rate_review),
          label: const Text('Write a Review'),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
        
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
                    RatingBar.builder(
                      initialRating: product.rating,
                      minRating: 0,
                      direction: Axis.horizontal,
                      allowHalfRating: true,
                      itemCount: 5,
                      ignoreGestures: true,
                      itemSize: 16,
                      itemBuilder: (context, _) => const Icon(
                        Icons.star,
                        color: Colors.amber,
                      ),
                      onRatingUpdate: (rating) {},
                    ),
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
          return SkeletonLoading.horizontalList(height: 230);
        } else if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle('You May Also Like', theme),
            const SizedBox(height: 16),
            SizedBox(
              height: 320,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: snapshot.data!.length,
                itemBuilder: (context, index) {
                  final product = snapshot.data![index];
                  final String heroTag = 'related_product_${product.id}_$index';
                  
                  return Container(
                    width: 200,
                    margin: const EdgeInsets.only(right: 16),
                    child: ProductCard(
                      id: product.id,
                      name: product.name,
                      description: product.description,
                      price: product.price,
                      imageUrl: product.imageUrl,
                      category: product.category,
                      color: product.color,
                      images: product.images,
                      brand: product.brand,
                      countInStock: product.countInStock,
                      rating: product.rating,
                      numReviews: product.numReviews,
                      material: product.material,
                      discount: product.discount,
                      heroTag: heroTag,
                      onPress: () {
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
                    ),
                  );
                },
              ),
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

  double _calculateOriginalPrice(double discountedPrice, double discountPercentage) {
    if (discountPercentage > 0) {
      return discountedPrice / (1 - (discountPercentage / 100));
    }
    return discountedPrice;
  }

  Color _mapColorNameToColor(String colorName) {
    switch (colorName.toLowerCase()) {
      case 'black':
        return Colors.black;
      case 'white':
        return Colors.white;
      case 'blue':
        return Colors.blue;
      case 'brown':
        return Colors.brown;
      case 'red':
        return Colors.red;
      case 'grey':
        return Colors.grey;
      case 'green':
        return Colors.green;
      case 'purple':
        return Colors.purple;
      case 'pink':
        return Colors.pink;
      case 'yellow':
        return Colors.yellow;
      case 'orange':
        return Colors.orange;
      default:
        return Colors.transparent; // Fallback for unknown colors
    }
  }

  bool _isLightColor(Color color) {
    // Check if a color is light (to determine text color)
    return color.computeLuminance() > 0.5;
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

class _ReviewBottomSheet extends StatefulWidget {
  final Function(String, int) onSubmit;

  const _ReviewBottomSheet({required this.onSubmit});

  @override
  State<_ReviewBottomSheet> createState() => _ReviewBottomSheetState();
}

class _ReviewBottomSheetState extends State<_ReviewBottomSheet> {
  final TextEditingController _reviewController = TextEditingController();
  int _rating = 4;
  
  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16,
        right: 16,
        top: 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Write a Review',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          const Text('Your Rating'),
          const SizedBox(height: 8),
          Center(
            child: RatingBar.builder(
              initialRating: _rating.toDouble(),
              minRating: 1,
              direction: Axis.horizontal,
              allowHalfRating: false,
              itemCount: 5,
              itemPadding: const EdgeInsets.symmetric(horizontal: 4.0),
              itemBuilder: (context, _) => const Icon(
                Icons.star,
                color: Colors.amber,
              ),
              onRatingUpdate: (rating) {
                setState(() {
                  _rating = rating.toInt();
                });
              },
            ),
          ),
          const SizedBox(height: 16),
          const Text('Your Review'),
          const SizedBox(height: 8),
          TextField(
            controller: _reviewController,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: 'Share your experience with this product...',
            ),
            maxLines: 5,
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                if (_reviewController.text.trim().isNotEmpty) {
                  widget.onSubmit(_reviewController.text, _rating);
                }
              },
              child: const Text('Submit Review'),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}