import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/features/products/presentation/providers/recently_viewed_provider.dart';
import 'package:zemen/shared/widgets/skeleton_loading.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import 'package:logger/logger.dart';
import 'package:zemen/features/checkout/presentation/screens/payment_method_screen.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:share_plus/share_plus.dart';
import 'package:zemen/features/home/presentation/widgets/product_grid.dart';
import 'package:zemen/features/products/presentation/screens/product_detail_screen/product_detail_info_section.dart';
import 'package:zemen/shared/widgets/login_promotional_sheet.dart';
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
      // Add to recently viewed when product details load
    _productFuture.then((product) {
      // Add to recently viewed products
      ref.read(recentlyViewedProvider.notifier).addProduct(product);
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
    // Don't open gallery if no images or index is out of bounds
    if (images.isEmpty || initialIndex >= images.length || initialIndex < 0) {
      return;
    }
    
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
  }  Widget _buildDesktopLayout(BuildContext context, Product product) {
    return SingleChildScrollView(
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left Column: Image Carousel and Reviews
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildImageCarousel(product),
                    const SizedBox(height: 24),                    // Reviews section - using single source of truth
                    _buildSectionTitle('Customer Reviews', Theme.of(context)),
                    const SizedBox(height: 16),
                    // Reviews content that expands based on content
                    ReviewsSection(productId: product.id),
                  ],
                ),
              ),
              
              const SizedBox(width: 24),

              // Right Column: Product Details - Using the new component
              Expanded(
                flex: 3,
                child: ProductDetailRightSection(
                  product: product,
                  createCartItemCallback: (product, quantity) => ProductGrid.createDefaultCartItem(product).copyWith(quantity: quantity),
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
              createCartItemCallback: (product, quantity) => ProductGrid.createDefaultCartItem(product).copyWith(quantity: quantity),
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
                    ),                    onPressed: () async {
                      final authState = ref.read(authServiceProvider);
                      
                      if (isInWishlist) {
                        wishlistNotifier.removeFromWishlist(product.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Removed from wishlist')),
                        );                      } else {
                        wishlistNotifier.addToWishlist(
                          ProductGrid.createDefaultCartItem(product).copyWith(quantity: quantity),
                        );
                        
                        // Show promotional bottom sheet for guest users
                        if (!authState.isAuthenticated) {
                          // Use a slight delay to ensure the action is processed first
                          Future.delayed(const Duration(milliseconds: 100), () {
                            LoginPromotionalSheet.show(context);
                          });
                        }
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
    
    // Handle empty images array
    if (product.images.isEmpty) {
      return Container(
        height: imageHeight,
        color: Colors.grey[200],
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.image_not_supported, 
                 color: Colors.grey.shade400, 
                 size: 80),
            const SizedBox(height: 16),
            Text(
              'No images available',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 16),
            ),
          ],
        ),
      );
    }
    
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
            // Ensure index is within bounds
            if (index >= product.images.length) {
              return Container(
                color: Colors.grey[200],
                child: const Center(
                  child: Icon(Icons.error_outline, color: Colors.grey),
                ),
              );
            }
            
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
                tag: '${widget.heroTag}_${DateTime.now().millisecondsSinceEpoch}',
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
    // Handle empty images array
    if (images.isEmpty) {
      return const SizedBox.shrink();
    }
    
    return SizedBox(
      height: 80,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: images.length,
        itemBuilder: (context, index) {
          // Ensure index is within bounds
          if (index >= images.length) {
            return const SizedBox.shrink();
          }
          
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
              if (product.colors.isNotEmpty) ...[
                _buildSectionTitle('Color', theme),
                const SizedBox(height: 12),
                SizedBox(
                  height: 50,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: product.colors.length,                    itemBuilder: (context, index) {
                      // Ensure index is within bounds
                      if (index >= product.colors.length) {
                        return const SizedBox.shrink();
                      }
                      
                      final colorName = product.colors[index];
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
      builder: (context, snapshot) {        if (snapshot.connectionState == ConnectionState.waiting) {
          return SkeletonLoading.productGrid(
            crossAxisCount: 4,
            itemCount: 8,
            aspectRatio: 0.7,
          );} else if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [            Padding(
              padding: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 16.0),
              child: _buildSectionTitle('You May Also Like', theme),
            ),
            ProductGrid(
              products: snapshot.data!,
              isLoading: false,
              createCartItemCallback: (product) => ProductGrid.createDefaultCartItem(product),
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              physics: const NeverScrollableScrollPhysics(),
              heroTagPrefix: 'product_detail_suggestions',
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
                      final cartItem = ProductGrid.createDefaultCartItem(product).copyWith(quantity: quantity);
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
                      final item = ProductGrid.createDefaultCartItem(product).copyWith(quantity: quantity);
                      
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
  bool _showGestureHint = true;
  @override
  void initState() {
    super.initState();
    // Ensure initial index is within bounds
    _currentIndex = widget.images.isEmpty ? 0 : 
                   (widget.initialIndex >= widget.images.length ? 0 : widget.initialIndex);
    _pageController = PageController(initialPage: _currentIndex);
    
    // Auto-hide gesture hint after 3 seconds
    if (_showGestureHint) {
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted) {
          setState(() => _showGestureHint = false);
        }
      });
    }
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
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
        actions: [
          // Share button
          IconButton(
            onPressed: () => _shareCurrentImage(),
            icon: const Icon(Icons.share, color: Colors.white),
          ),
          // Info button for zoom controls
          IconButton(
            onPressed: () => _showZoomInfo(context),
            icon: const Icon(Icons.info_outline, color: Colors.white),
          ),
        ],
      ),
      body: Stack(
        children: [
          // Main Photo Gallery
          PhotoViewGallery.builder(
            scrollPhysics: const BouncingScrollPhysics(),
            builder: (BuildContext context, int index) {
              // Ensure index is within bounds
              if (index >= widget.images.length || widget.images.isEmpty) {
                return PhotoViewGalleryPageOptions(
                  imageProvider: const AssetImage('assets/images/placeholder.png'),
                  initialScale: PhotoViewComputedScale.contained,
                );
              }
              
              return PhotoViewGalleryPageOptions(
                imageProvider: NetworkImage(widget.images[index]),
                initialScale: PhotoViewComputedScale.contained,
                minScale: PhotoViewComputedScale.contained * 0.5,
                maxScale: PhotoViewComputedScale.covered * 3.0,
                heroAttributes: PhotoViewHeroAttributes(tag: 'gallery_${widget.images[index]}'),
                // Enhanced loading and error handling
                loadingBuilder: (context, event) {
                  if (event == null) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    );
                  }
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                          value: event.cumulativeBytesLoaded / (event.expectedTotalBytes ?? 1),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Loading image...',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
                        ),
                      ],
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: Colors.white.withValues(alpha: 0.7),
                          size: 48,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Failed to load image',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
                        ),
                      ],
                    ),
                  );
                },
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
          
          // Enhanced thumbnail navigation at bottom
          Positioned(
            bottom: 20,
            left: 0,
            right: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Navigation controls
                if (widget.images.length > 1)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Previous button
                        _buildNavButton(
                          icon: Icons.chevron_left,
                          onPressed: _currentIndex > 0 ? _goToPrevious : null,
                        ),
                        const SizedBox(width: 24),
                        // Current position indicator
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                          ),
                          child: Text(
                            '${_currentIndex + 1} / ${widget.images.length}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 24),
                        // Next button
                        _buildNavButton(
                          icon: Icons.chevron_right,
                          onPressed: _currentIndex < widget.images.length - 1 ? _goToNext : null,
                        ),
                      ],
                    ),
                  ),
                
                // Thumbnail strip
                if (widget.images.length > 1)
                  Container(
                    height: 60,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: widget.images.length,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemBuilder: (context, index) {
                        return _buildThumbnail(index);
                      },
                    ),
                  ),
              ],
            ),
          ),
          
          // Gesture instruction overlay (shows briefly on first load)
          if (_showGestureHint)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.3),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    margin: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.touch_app, color: Colors.white, size: 32),
                        const SizedBox(height: 12),
                        const Text(
                          'Pinch to zoom • Double tap to fit',
                          style: TextStyle(color: Colors.white, fontSize: 16),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: () => setState(() => _showGestureHint = false),
                          child: const Text('Got it', style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildNavButton({required IconData icon, VoidCallback? onPressed}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
      ),
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(
          icon,
          color: onPressed != null ? Colors.white : Colors.white.withValues(alpha: 0.4),
          size: 28,
        ),
      ),
    );
  }

  Widget _buildThumbnail(int index) {
    final isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () => _jumpToImage(index),
      child: Container(
        width: 50,
        height: 50,
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.3),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Image.network(
            widget.images[index],
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              color: Colors.grey.withValues(alpha: 0.3),
              child: const Icon(Icons.image, color: Colors.white, size: 20),
            ),
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return Container(
                color: Colors.grey.withValues(alpha: 0.3),
                child: const Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 1,
                    color: Colors.white,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _goToPrevious() {
    if (_currentIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _goToNext() {
    if (_currentIndex < widget.images.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _jumpToImage(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _shareCurrentImage() {
    if (widget.images.isNotEmpty && _currentIndex < widget.images.length) {
      // Share the current image URL
      Share.share(
        'Check out this image: ${widget.images[_currentIndex]}',
        subject: 'Product Image',
      );
    }
  }

  void _showZoomInfo(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black.withValues(alpha: 0.9),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Zoom Controls', style: TextStyle(color: Colors.white)),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('• Pinch to zoom in/out', style: TextStyle(color: Colors.white)),
            Text('• Double tap to fit/fill', style: TextStyle(color: Colors.white)),
            Text('• Drag to pan when zoomed', style: TextStyle(color: Colors.white)),
            Text('• Swipe to change images', style: TextStyle(color: Colors.white)),
            Text('• Tap thumbnails to jump', style: TextStyle(color: Colors.white)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}