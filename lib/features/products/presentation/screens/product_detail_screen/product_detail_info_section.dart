import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/features/checkout/presentation/screens/payment_method_screen.dart';
import 'package:zemen/shared/widgets/expandable_text.dart';
import 'package:zemen/features/products/presentation/widgets/reviews/reviews_section.dart';
import 'package:zemen/app/theme/utils/color_utils.dart';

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
  ConsumerState<ProductDetailRightSection> createState() => _ProductDetailRightSectionState();
}

class _ProductDetailRightSectionState extends ConsumerState<ProductDetailRightSection> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int selectedColorIndex = 0;
  int quantity = 1;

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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final isTablet = screenWidth > 768 && screenWidth <= 1024;
    final isMobile = screenWidth <= 768;

    return SizedBox(
      height: isMobile ? null : (isTablet ? 500.0 : 700.0),
      child: SingleChildScrollView(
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
      ),
    );
  }

  Widget _buildProductHeader(Product product, ThemeData theme) {
    final bool hasDiscount = product.discount != null && product.discount! > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                product.name,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.share_outlined),
              onPressed: () => widget.shareProductCallback(product),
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
                        widget.createCartItemCallback(product, quantity),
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
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Text(
              'Price: ${product.price.toStringAsFixed(2)} kr',
              style: theme.textTheme.headlineMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (hasDiscount) ...[
              const SizedBox(width: 8),
              Text(
                '${product.discount!.toStringAsFixed(0)}% OFF',
                style: TextStyle(
                  color: Colors.red.shade800,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Text(
              'Size:',
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 8),
            ...['XS', 'S', 'M', 'L', 'XL', '2X', '3X'].map((size) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                child: ChoiceChip(
                  label: Text(size),
                  selected: false,
                  onSelected: (selected) {},
                ),
              );
            }).toList(),
          ],
        ),
      ],
    );
  }

  Widget _buildDetailsContent(Product product, ThemeData theme, MediaQueryData mediaQuery) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Description section
        _buildSectionTitle('About this product', theme),
        const SizedBox(height: 12),
        ExpandableText(
          product.description,
          maxLines: 5,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: ColorUtils.withAlpha(theme.colorScheme.onSurface, 204),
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
        
        // Bottom action buttons
        _buildActionButtons(product),
        
        const SizedBox(height: 24),
        
        // Reviews section
        ReviewsSection(productId: product.id),
      ],
    );
  }

  Widget _buildDetailsContentForSmallScreens(Product product, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('About this product', theme),
        const SizedBox(height: 12),
        ExpandableText(
          product.description,
          maxLines: 5,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: ColorUtils.withAlpha(theme.colorScheme.onSurface, 204),
            height: 1.5,
          ),
        ),
        const SizedBox(height: 24),
        _buildProductActions(product, theme),
        const SizedBox(height: 24),
        _buildDeliveryInfo(theme),
        const SizedBox(height: 24),
        _buildActionButtons(product),
        const SizedBox(height: 24),
        ReviewsSection(productId: product.id),
      ],
    );
  }

  Widget _buildActionButtons(Product product) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth <= 768;

    // Skip rendering these buttons for small screens or mobile devices
    if (isSmallScreen) {
      return const SizedBox.shrink();
    }

    final colorScheme = Theme.of(context).colorScheme;

    return Row(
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
                  final cartItem = widget.createCartItemCallback(product, quantity);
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
                  final item = widget.createCartItemCallback(product, quantity);
                  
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
                final color = ColorUtils.mapNameToColor(colorName);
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
                            color: ColorUtils.withAlpha(Colors.black, 26),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: isSelected
                        ? Icon(
                            Icons.check,
                            color: ColorUtils.contrastingTextColor(color),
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
                border: Border.all(color: ColorUtils.withAlpha(theme.colorScheme.outline, 51)),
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
                color: ColorUtils.withAlpha(theme.colorScheme.onSurface, 153),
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
    final bool isEnabled = onPressed != null;
    final Color backgroundColor = isEnabled 
        ? theme.colorScheme.primary
        : ColorUtils.withAlpha(theme.colorScheme.surfaceContainerHighest, 77);
    
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: backgroundColor,
        boxShadow: isEnabled
            ? [
                BoxShadow(
                  color: ColorUtils.withAlpha(theme.colorScheme.primary, 77),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: IconButton(
        icon: Icon(icon),
        onPressed: onPressed,
        color: isEnabled 
            ? Colors.white 
            : ColorUtils.withAlpha(theme.colorScheme.onSurface, 97),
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
        border: Border.all(color: ColorUtils.withAlpha(theme.colorScheme.outline, 51)),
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
              color: ColorUtils.withAlpha(theme.colorScheme.primary, 26),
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
                    color: ColorUtils.withAlpha(theme.colorScheme.onSurface, 153),
                  ),
                ),
              ],
            ),
          ),
        ],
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
}