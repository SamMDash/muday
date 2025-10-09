import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/reviews/presentation/reviews/reviews_section.dart';
import 'dart:io';
import 'package:flutter/foundation.dart'; // Import kIsWeb
import 'package:zemen/features/products/presentation/widgets/product_card.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/shared/widgets/skeleton_loading.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/products/presentation/screens/product_detail_screen/product_detail_screen.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/shared/widgets/login_promotional_sheet.dart';

class ProductDetailRightSection extends ConsumerStatefulWidget {
  final Product product;
  final Function(Product, int) createCartItemCallback;
  final Function(Product) shareProductCallback;

  const ProductDetailRightSection({
    super.key,
    required this.product,
    required this.createCartItemCallback,
    required this.shareProductCallback,
  });

  @override
  ConsumerState<ProductDetailRightSection> createState() =>
      _ProductDetailRightSectionState();
}

class _ProductDetailRightSectionState
    extends ConsumerState<ProductDetailRightSection>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isAccordionExpanded = false; // State for accordion expansion

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _handleProductDetailsTap(BuildContext context) {
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      // Open bottom sheet on mobile
      showModalBottomSheet(
        context: context,
        builder:
            (context) => Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                'Available In Medium Wash\nStraight Leg Jean\nNon Stretch Denim\nRipped\nHidden Button Fly\n5 Pocket\n31.5" Inseam\n12" High Rise\nDisclaimer: Due To The Distressing Process, Each Garment Is Unique\n100% Cotton\nImported',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
      );
    } else {
      // Toggle accordion on web and other platforms
      setState(() {
        _isAccordionExpanded = !_isAccordionExpanded;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final isTablet = screenWidth > 768 && screenWidth <= 1024;
    final isMobile = screenWidth <= 768;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProductHeader(widget.product, theme),
          const SizedBox(height: 16),
          if (isMobile || isTablet) ...[
            _buildDetailsContentForSmallScreens(widget.product, theme),
          ] else ...[
            _buildDetailsContent(widget.product, theme, mediaQuery),
          ],
        ],
      ),
    );
  }

  Widget _buildProductHeader(Product product, ThemeData theme) {
    final List<String> sizeOptions = _getSizeOptionsForProduct(product);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                product.name,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            // Rating section
            Row(
              children: [
                Row(
                  children: List.generate(5, (index) {
                    return Icon(
                      index < product.rating.floor()
                          ? Icons.star
                          : (index < product.rating
                              ? Icons.star_half
                              : Icons.star_outline),
                      color: Colors.amber,
                      size: 20,
                    );
                  }),
                ),
                const SizedBox(width: 4),
                Text(
                  "(${product.numReviews})",
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Price and promotional message
        Text(
          '€${product.price.toStringAsFixed(2)}',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '30-90% Off Sitewide! Prices as Marked',
          style: TextStyle(
            color: Colors.red.shade800,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 24),

        // Size section
        Row(
          children: [
            Text(
              'Size',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: () {
                // Handle size guide
              },
              child: Text(
                'View Size Guide',
                style: TextStyle(
                  decoration: TextDecoration.underline,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children:
              sizeOptions
                  .map(
                    (size) => OutlinedButton(
                      onPressed: () {
                        // Handle size selection
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      child: Text(size),
                    ),
                  )
                  .toList(),
        ),
        const SizedBox(height: 24),

        // Color section if product has color options
        if (product.colors.isNotEmpty) ...[
          Text(
            product.selectedColor != null
                ? product.selectedColor!
                : product.colors.first,
            style: theme.textTheme.titleMedium!.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children:
                product.colors.map((color) {
                  final isSelected = color == product.selectedColor;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Container(
                      padding: isSelected ? const EdgeInsets.all(2) : null,
                      decoration:
                          isSelected
                              ? BoxDecoration(
                                border: Border.all(
                                  color: theme.colorScheme.primary,
                                ),
                                shape: BoxShape.circle,
                              )
                              : null,
                      child: Container(
                        width: isSelected ? 24 : 28,
                        height: isSelected ? 24 : 28,
                        decoration: BoxDecoration(
                          color: _getColorFromString(color),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  );
                }).toList(),
          ),
        ],
      ],
    );
  }

  List<String> _getSizeOptionsForProduct(Product product) {
    // Define size options based on product type or category
    switch (product.category.toLowerCase()) {
      case 'jeans':
        return [
          '0',
          '1',
          '3',
          '5',
          '7',
          '9',
          '11',
          '13',
          '15',
          '14 Plus',
          '16 Plus',
          '18 Plus',
          '20 Plus',
          '22 Plus',
        ];
      case 'sweaters':
      case 'tops':
      default:
        return ['XS', 'S', 'M', 'L', 'XL', '1X', '2X', '3X'];
    }
  }

  Color _getColorFromString(String colorName) {
    // Map color names to Color objects
    switch (colorName.toLowerCase()) {
      case 'pink':
        return Colors.pink;
      case 'black':
        return Colors.black;
      case 'medium wash':
        return const Color(0xFF7C98B4); // Denim blue color
      default:
        return Colors.grey;
    }
  }

  Widget _buildShippingSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Shipping', theme),
        const SizedBox(height: 12),

        // Standard Delivery
        Row(
          children: [
            Icon(Icons.local_shipping, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Text(
              'Standard Delivery',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Estimated delivery Saturday, May 31',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 12),

        // 30-Day Returns as Link
        GestureDetector(
          onTap: () {
            // Handle tap
          },
          child: Text(
            '30-Day Returns: Store Credit',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
              decoration: TextDecoration.underline,
              color: theme.colorScheme.primary,
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Bordered container
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: theme.dividerColor),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              // Product Details Accordion Header
              ListTile(
                leading: Icon(Icons.checkroom, color: theme.iconTheme.color),
                title: Text(
                  'Product Details',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                trailing: Icon(
                  _isAccordionExpanded
                      ? Icons.expand_less
                      : Icons.chevron_right,
                  color: theme.iconTheme.color,
                ),
                onTap: () => _handleProductDetailsTap(context),
              ),

              // Accordion Body (outside ListTile to preserve alignment)
              if (_isAccordionExpanded)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: theme.shadowColor.withValues(alpha: 0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Available In:',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Medium Wash\nStraight Leg Jean\nNon Stretch Denim\nRipped\nHidden Button Fly\n5 Pocket\n31.5" Inseam\n12" High Rise',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Disclaimer:',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.error,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Due To The Distressing Process, Each Garment Is Unique',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.5,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Material:',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '100% Cotton\nImported',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),

              const Divider(height: 1),

              // Non Stretch Row
              ListTile(
                leading: Icon(Icons.straighten, color: theme.iconTheme.color),
                title: Text(
                  'Non Stretch',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                trailing: Icon(Icons.chevron_right),
                onTap: () {
                  // Stretch details
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDetailsContent(
    Product product,
    ThemeData theme,
    MediaQueryData mediaQuery,
  ) {
    final screenWidth = mediaQuery.size.width;
    final isDesktop = screenWidth > 1024;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        // Shipping section
        _buildShippingSection(theme),
        const SizedBox(height: 24),
        // Style It With section
        _buildStyleItWithSection(product, theme),
        // Reviews section - only show on non-desktop screens
        if (!isDesktop) ...[
          const SizedBox(height: 24),
          ReviewsSection(productId: product.id),
        ],
      ],
    );
  }

  Widget _buildDetailsContentForSmallScreens(Product product, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        // Shipping section
        _buildShippingSection(theme),
        const SizedBox(height: 24),
        // Style It With section
        _buildStyleItWithSection(product, theme),
        const SizedBox(height: 24),
        ReviewsSection(productId: product.id),
      ],
    );
  }

  Widget _buildSectionTitle(String title, ThemeData theme) {
    return Text(
      title,
      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
    );
  }

  Widget _buildStyleItWithSection(Product product, ThemeData theme) {
    return FutureBuilder<List<Product>>(
      future: _fetchRelatedProducts(product.category),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SkeletonLoading.productGrid(
            crossAxisCount: 1,
            itemCount: 4,
            aspectRatio: 1.5,
          );
        } else if (snapshot.hasError ||
            !snapshot.hasData ||
            snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }

        final relatedProducts = snapshot.data!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle('Style It With', theme),
            const SizedBox(height: 12),
            SizedBox(
              height: 180, // Increased height for better visibility
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: relatedProducts.length,
                itemBuilder: (context, index) {
                  final product = relatedProducts[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 16.0),
                    child: SizedBox(
                      width: 140, // Increased width for each card
                      child: ProductCard(
                        id: product.id,
                        name: product.name,
                        description: product.description,
                        price: product.price,
                        imageUrl:
                            product.images.isNotEmpty
                                ? product.images.first
                                : product.imageUrl,
                        category: product.category,
                        color: product.colors,
                        images: product.images,
                        brand: product.brand,
                        countInStock: product.stock,
                        rating: product.rating,
                        numReviews: product.reviewCount,
                        material: product.material,
                        discount: product.discount ?? 0,
                        isNew: false,
                        isFavorite: ref
                            .read(wishlistProvider)
                            .isInWishlist(product.id),
                        onPress: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder:
                                  (context) => ProductDetailScreen(
                                    productId: product.id,
                                  ),
                            ),
                          );
                        },
                        onFavorite: () async {
                          final wishlistNotifier = ref.read(
                            wishlistProvider.notifier,
                          );
                          final isInWishlist = ref
                              .read(wishlistProvider)
                              .isInWishlist(product.id);
                          final authState = ref.read(authServiceProvider);

                          if (isInWishlist) {
                            wishlistNotifier.removeFromWishlist(product.id);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Removed from wishlist'),
                                ),
                              );
                            }
                          } else {
                            wishlistNotifier.addToWishlist(
                              _createCartItem(product, 1),
                            );

                            // Show promotional bottom sheet for guest users
                            if (!authState.isAuthenticated && mounted) {
                              // Show immediately without delay to avoid async context issues
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (mounted) {
                                  LoginPromotionalSheet.show(context);
                                }
                              });
                            }
                          }
                        },
                        onAddToCart: () {
                          final cartItem = _createCartItem(product, 1);
                          ref
                              .read(cartProviderNotifier.notifier)
                              .addToCart(cartItem);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Added to cart')),
                            );
                          }
                        },
                      ),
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

  Future<List<Product>> _fetchRelatedProducts(String category) async {
    final productService = ProductService();
    final products = await productService.fetchProductsByCategory(category);
    return products;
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
      color: product.colors,
      images: product.images,
      brand: product.brand,
      countInStock: product.countInStock,
      numReviews: product.numReviews,
      rating: product.rating,
      material: product.material,
    );
  }
}
