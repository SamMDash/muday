import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/models/product.dart';
import 'package:zemen/models/cart_item.dart';
import 'package:zemen/services/products/product_service.dart';
import 'package:zemen/services/products/review_service.dart';
import 'package:zemen/services/authentication/core/auth_service.dart';
import 'package:zemen/providers/cart_provider.dart';
import 'package:zemen/providers/wishlist_provider.dart';
import 'package:zemen/providers/recently_viewed_provider.dart'; // Add import for recently viewed provider
import 'package:zemen/providers/recommendation_provider.dart'; // Add import for recommendation provider
import 'package:zemen/widgets/reviews/reviews_section.dart';
import 'package:logger/logger.dart';
import 'package:zemen/screens/tabs/cart_screen/payment_screen.dart';
// Add import for token storage

class ProductDetailScreen extends ConsumerStatefulWidget {
  final String productId;
  final String? heroTag; // Add heroTag parameter

  const ProductDetailScreen({
    super.key, 
    required this.productId,
    this.heroTag, // Make heroTag optional
  });

  @override
  ConsumerState<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  final ProductService _productService = ProductService();
  int selectedColorIndex = 0;
  int quantity = 1;
  late Future<Product> _productFuture;
  late Future<List<Product>> _relatedProductsFuture = Future.value([]);

  @override
  void initState() {
    super.initState();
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: FutureBuilder<Product>(
          future: _productFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting || !snapshot.hasData) {
              return const Text('Loading...');
            }
            return Text(snapshot.data!.name);
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: () {/* Add share functionality */},
          ),
        ],
      ),
      body: FutureBuilder<Product>(
        future: _fetchProductDetails(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildShimmerLoader();
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData) {
            return const Center(child: Text('Product not found'));
          }

          final product = snapshot.data!;
          return Stack(
            children: [
              SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildImageCarousel(product),
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildProductHeader(product, theme),
                          const SizedBox(height: 16),
                          _buildPriceSection(product, theme),
                          const SizedBox(height: 24),
                          _ProductActionsWidget(
                            product: product,
                          ),
                          const SizedBox(height: 24),
                          _buildSectionTitle('Description', theme),
                          Text(
                            product.description,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 24),
                          _buildSpecifications(product, theme),
                          const SizedBox(height: 24),
                          _buildReviewsSection(product, theme),
                          const SizedBox(height: 24),
                          _buildReviewFormSection(theme),
                          const SizedBox(height: 24),
                          FutureBuilder<List<Product>>(
                            future: _relatedProductsFuture,
                            builder: (context, relatedSnapshot) {
                              if (relatedSnapshot.connectionState == ConnectionState.waiting) {
                                return const CircularProgressIndicator();
                              } else if (relatedSnapshot.hasError) {
                                return Center(child: Text('Error: ${relatedSnapshot.error}'));
                              } else if (!relatedSnapshot.hasData || relatedSnapshot.data!.isEmpty) {
                                return const SizedBox.shrink();
                              }

                              final relatedProducts = relatedSnapshot.data!;
                              return _RelatedProductsWidget(products: relatedProducts);
                            },
                          ),
                          const SizedBox(height: 80),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _buildBottomActionBar(context, colorScheme),
            ],
          );
        },
      ),
    );
  }

  Widget _buildImageCarousel(Product product) {
    return CarouselSlider.builder(
      itemCount: product.images.length,
      options: CarouselOptions(
        autoPlay: true,
        aspectRatio: 1,
        viewportFraction: 1,
        enlargeCenterPage: true,
      ),
      itemBuilder: (context, index, realIndex) {
        // Use the provided heroTag if available, otherwise generate a default one
        if (widget.heroTag != null) {
          return Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Hero(
              tag: widget.heroTag!,
              child: _buildProductImage(product.images[index]),
            ),
          );
        }
        
        return Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
          ),
          child: _buildProductImage(product.images[index]),
        );
      },
    );
  }
  
  // Helper method to build the product image with consistent error handling
  Widget _buildProductImage(String imageUrl) {
    return Image.network(
      imageUrl,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        // Local fallback when image loading fails
        return Container(
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.image_not_supported_outlined, 
                size: 50, 
                color: Colors.grey.shade400
              ),
              const SizedBox(height: 8),
              Text(
                'Image not available',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ],
          ),
        );
      },
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Center(
          child: CircularProgressIndicator(
            value: loadingProgress.expectedTotalBytes != null
                ? loadingProgress.cumulativeBytesLoaded / 
                  loadingProgress.expectedTotalBytes!
                : null,
          ),
        );
      },
    );
  }

  Widget _buildProductHeader(Product product, ThemeData theme) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.star, color: Colors.amber, size: 20),
                  const SizedBox(width: 4),
                  Text(
                    '${product.rating} (${product.reviewsCount} reviews)',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ],
          ),
        ),
        Chip(
          label: Text('${product.stock} in stock'),
          backgroundColor: product.stock > 5 
              ? Colors.green.shade100 
              : Colors.orange.shade100,
          labelStyle: TextStyle(
            color: product.stock > 5 ? Colors.green : Colors.orange,
          ),
        ),
      ],
    );
  }

  Widget _buildPriceSection(Product product, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Price:',
            style: theme.textTheme.titleMedium,
          ),
          Text(
            '\$${product.price.toStringAsFixed(2)}',
            style: theme.textTheme.headlineMedium?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecifications(Product product, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Specifications', theme),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemCount: product.specifications.length,
          itemBuilder: (context, index) {
            return Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade200),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                product.specifications[index],
                style: theme.textTheme.bodyMedium,
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildReviewsSection(Product product, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ReviewsSection(productId: product.id),
      ],
    );
  }

  Widget _buildReviewFormSection(ThemeData theme) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle('Write a Review', theme),
            const SizedBox(height: 16),
            ReviewForm(onSubmit: (context, reviewText, rating) {
              _postReview(context, reviewText, rating);
            }),
          ],
        ),
      ),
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

  Widget _buildBottomActionBar(BuildContext context, ColorScheme colorScheme) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Consumer(
        builder: (context, ref, child) {
          final wishlistState = ref.watch(wishlistProvider);
          final wishlistNotifier = ref.read(wishlistProvider.notifier);
          final cartNotifier = ref.read(cartProviderNotifier.notifier);
          final isInWishlist = wishlistState.isInWishlist(widget.productId);
          
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              boxShadow: [
                const BoxShadow(
                  color: Colors.black12,
                  blurRadius: 8,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: FutureBuilder<Product>(
                future: _productFuture,
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  
                  final product = snapshot.data!;
                  
                  // Create CartItem from Product
                  CartItem createCartItem() {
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
                  
                  return Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: isInWishlist ? Colors.red.shade50 : Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: IconButton(
                          icon: Icon(
                            isInWishlist ? Icons.favorite : Icons.favorite_border,
                            color: isInWishlist ? Colors.red : Colors.grey.shade700,
                          ),
                          onPressed: () {
                            if (isInWishlist) {
                              wishlistNotifier.removeFromWishlist(product.id);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Removed from wishlist')),
                              );
                            } else {
                              wishlistNotifier.addToWishlist(createCartItem());
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Added to wishlist')),
                              );
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 16),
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
                                cartNotifier.addToCart(createCartItem());
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Added to cart')),
                                );
                              } 
                            : null,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildShimmerLoader() {
    return ListView.builder(
      itemCount: 5,
      itemBuilder: (context, index) {
        return Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(12),
          ),
          height: 100,
        );
      },
    );
  }
}

class ReviewForm extends StatefulWidget {
  final void Function(BuildContext context, String reviewText, int rating) onSubmit;

  const ReviewForm({super.key, required this.onSubmit});

  @override
  State<ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<ReviewForm> {
  final _formKey = GlobalKey<FormState>();
  final _reviewController = TextEditingController();
  int _rating = 1;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            controller: _reviewController,
            decoration: const InputDecoration(labelText: 'Your Review'),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter your review';
              }
              return null;
            },
          ),
          const SizedBox(height: 8),
          Row(
            children: List.generate(5, (index) => GestureDetector(
              onTap: () {
                setState(() {
                  _rating = index + 1;
                });
              },
              child: Icon(
                index < _rating ? Icons.star : Icons.star_border,
                color: Colors.amber,
                size: 32,
              ),
            )),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              if (_formKey.currentState?.validate() ?? false) {
                widget.onSubmit(context, _reviewController.text, _rating);
                _reviewController.clear();
                setState(() {
                  _rating = 1;
                });
              }
            },
            child: const Text('Submit Review'),
          ),
        ],
      ),
    );
  }
}

// Helper widgets for product detail actions
class _ProductActionsWidget extends ConsumerStatefulWidget {
  final Product product;

  const _ProductActionsWidget({
    required this.product,
  });

  @override
  ConsumerState<_ProductActionsWidget> createState() => _ProductActionsWidgetState();
}

class _ProductActionsWidgetState extends ConsumerState<_ProductActionsWidget> {
  int selectedColorIndex = 0;
  int quantity = 1;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cartNotifier = ref.read(cartProviderNotifier.notifier);
    final screenWidth = MediaQuery.of(context).size.width;

    // Create CartItem from Product
    CartItem createCartItem() {
      return CartItem(
        id: widget.product.id,
        productId: widget.product.id,
        name: widget.product.name,
        price: widget.product.price,
        quantity: quantity,
        imageUrl: widget.product.imageUrl,
        description: widget.product.description,
        category: widget.product.category,
        color: widget.product.color,
        images: widget.product.images,
        brand: widget.product.brand,
        countInStock: widget.product.countInStock,
        numReviews: widget.product.numReviews,
        rating: widget.product.rating,
        material: widget.product.material,
      );
    }

    // Add to cart function
    void addToCart() {
      cartNotifier.addToCart(createCartItem());
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Added to cart')),
      );
    }

    // Build color and quantity in a responsive layout
    Widget buildColorAndQuantityRow() {
      // For smaller screens, stack the widgets vertically
      if (screenWidth < 400) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Color Selection
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Color',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: widget.product.color.asMap().entries.map((entry) {
                    final index = entry.key;
                    final colorName = entry.value;
                    final color = _mapColorNameToColor(colorName);
                    final isSelected = index == selectedColorIndex;

                    return GestureDetector(
                      onTap: () => setState(() {
                        selectedColorIndex = index;
                      }),
                      child: Container(
                        margin: const EdgeInsets.only(right: 12),
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected ? theme.colorScheme.primary : Colors.grey,
                            width: 2,
                          ),
                        ),
                        child: isSelected
                            ? Icon(
                                Icons.check,
                                size: 16,
                                color: _isLightColor(color) ? Colors.black : Colors.white,
                              )
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Quantity Selection
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Quantity',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: quantity > 1
                          ? () => setState(() {
                              quantity -= 1;
                            })
                          : null,
                      color: theme.colorScheme.primary,
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        quantity.toString(),
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed: quantity < widget.product.countInStock
                          ? () => setState(() {
                              quantity += 1;
                            })
                          : null,
                      color: theme.colorScheme.primary,
                    ),
                  ],
                ),
              ],
            ),
          ],
        );
      } 
      // For larger screens, show in one row
      else {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Color Selection
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Color',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: widget.product.color.asMap().entries.map((entry) {
                      final index = entry.key;
                      final colorName = entry.value;
                      final color = _mapColorNameToColor(colorName);
                      final isSelected = index == selectedColorIndex;

                      return GestureDetector(
                        onTap: () => setState(() {
                          selectedColorIndex = index;
                        }),
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected ? theme.colorScheme.primary : Colors.grey,
                              width: 2,
                            ),
                          ),
                          child: isSelected
                              ? Icon(
                                  Icons.check,
                                  size: 14,
                                  color: _isLightColor(color) ? Colors.black : Colors.white,
                                )
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            
            // Quantity Selection
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Quantity',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: quantity > 1
                            ? () => setState(() {
                                quantity -= 1;
                              })
                            : null,
                        color: theme.colorScheme.primary,
                        iconSize: 24,
                        padding: const EdgeInsets.all(4),
                        constraints: const BoxConstraints(),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          quantity.toString(),
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: quantity < widget.product.countInStock
                            ? () => setState(() {
                                quantity += 1;
                              })
                            : null,
                        color: theme.colorScheme.primary,
                        iconSize: 24,
                        padding: const EdgeInsets.all(4),
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Color and Quantity Row
        buildColorAndQuantityRow(),
        
        const SizedBox(height: 24),

        // Action Buttons
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                icon: const Icon(Icons.shopping_cart),
                label: const Text('Add to Cart'),
                onPressed: widget.product.countInStock > 0 ? addToCart : null,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.secondary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                icon: const Icon(Icons.credit_card),
                label: const Text('Buy Now'),
                onPressed: () {
                  // Add to cart and navigate directly to payment
                  if (widget.product.countInStock > 0) {
                    // Create the cart item
                    final item = createCartItem();
                    
                    // Add to cart
                    cartNotifier.addToCart(item);
                    
                    // Navigate directly to payment screen
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => PaymentScreen(
                          amount: widget.product.price * quantity,
                        ),
                      ),
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ],
    );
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
      default:
        return Colors.transparent; // Fallback for unknown colors
    }
  }

  bool _isLightColor(Color color) {
    // Check if a color is light (to determine text color)
    return color.computeLuminance() > 0.5;
  }
}

// Related products widget
class _RelatedProductsWidget extends StatelessWidget {
  final List<Product> products;

  const _RelatedProductsWidget({required this.products});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (products.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'You may also like',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 280,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: products.length,
            itemBuilder: (context, index) {
              final product = products[index];
              // Generate a unique hero tag for each related product
              final String heroTag = 'related_product_${product.id}_$index';
              
              return SizedBox(
                width: 180,
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  margin: const EdgeInsets.only(right: 16),
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ProductDetailScreen(
                            productId: product.id,
                            heroTag: heroTag, // Pass the unique hero tag
                          ),
                        ),
                      );
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Product Image with unique hero tag
                        SizedBox(
                          height: 180,
                          width: double.infinity,
                          child: Hero(
                            tag: heroTag,
                            child: Image.network(
                              product.imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  color: Colors.grey.shade200,
                                  child: const Icon(Icons.error_outline, size: 40),
                                );
                              },
                            ),
                          ),
                        ),
                        // Product Info
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                product.brand.toUpperCase(),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                product.name,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '\$${product.price.toStringAsFixed(2)}',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}