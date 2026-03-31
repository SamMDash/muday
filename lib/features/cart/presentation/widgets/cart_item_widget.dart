import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'dart:ui';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/shared/widgets/price_display.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import 'package:zemen/core/services/api/api_service.dart';
import 'package:zemen/features/products/data/models/product.dart';

/// Individual cart item widget that displays product information,
/// quantity controls, and actions like "Move to Wishlist"
class CartItemWidget extends ConsumerWidget {
  final CartItem item;

  const CartItemWidget({super.key, required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartNotifier = ref.read(cartProviderNotifier.notifier);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.15),
                width: 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product image
                _buildProductImage(),
                const SizedBox(width: 16),

                // Product details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildProductInfo(context),
                      const SizedBox(height: 8),
                      // Size/Color display
                      if (item.color.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppDesignSystem.warmGold.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            item.color.first.toUpperCase(),
                            style: AppDesignSystem.labelSmall.copyWith(
                              color: AppDesignSystem.warmBrown,
                              fontWeight: FontWeight.w700,
                              fontSize: 10,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                      _buildQuantityAndActions(cartNotifier, context),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProductImage() {
    return RepaintBoundary(
      child: Container(
        width: 100,
        height: 125,
        decoration: BoxDecoration(
          color: AppDesignSystem.warmCream.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: item.imageUrl.isNotEmpty
            ? ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  normalizeImageUrlForDisplay(item.imageUrl),
                  fit: BoxFit.cover,
                  cacheWidth: 200,
                  cacheHeight: 250,
                  errorBuilder: (context, error, stackTrace) {
                    return const Center(
                      child: Icon(
                        Icons.shopping_bag_rounded,
                        color: AppDesignSystem.warmGold,
                        size: 32,
                      ),
                    );
                  },
                ),
              )
            : const Icon(Icons.shopping_bag_rounded, color: AppDesignSystem.warmGold, size: 32),
      ),
    );
  }

  Widget _buildProductInfo(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.name.toUpperCase(),
          style: AppDesignSystem.labelMedium.copyWith(
            fontWeight: FontWeight.w900,
            color: AppDesignSystem.warmBrown,
            fontSize: 13,
            letterSpacing: 0.5,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        if (item.brand.isNotEmpty)
          Text(
            item.brand,
            style: AppDesignSystem.labelSmall.copyWith(
              color: AppDesignSystem.warmGold,
              fontWeight: FontWeight.w800,
            ),
          ),
        const SizedBox(height: 6),
        Row(
          children: [
            PriceDisplay(
              item.price,
              sourceCurrency: item.currency,
              style: AppDesignSystem.titleSmall.copyWith(
                color: AppDesignSystem.warmBrown,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(width: 8),
            if (item.discount > 0)
              PriceDisplay(
                item.price / (1 - (item.discount / 100)),
                sourceCurrency: item.currency,
                style: TextStyle(
                  fontSize: 12,
                  color: AppDesignSystem.warmBrown.withValues(alpha: 0.45),
                  fontWeight: FontWeight.w500,
                  decoration: TextDecoration.lineThrough,
                  decorationThickness: 1.5,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuantityAndActions(
    CartNotifier cartNotifier,
    BuildContext context,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Premium Quantity Controls
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: AppDesignSystem.warmGold.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              _buildQuantityButton(
                icon: Icons.remove_rounded,
                onTap: () => _handleDecreaseQuantity(cartNotifier, context),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  '${item.quantity}',
                  style: AppDesignSystem.labelLarge.copyWith(
                    color: AppDesignSystem.warmBrown,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              _buildQuantityButton(
                icon: Icons.add_rounded,
                onTap: () => cartNotifier.increaseQuantity(item.productId),
                isPrimary: true,
              ),
            ],
          ),
        ),
        
        // Circular action buttons
        Row(
          children: [
            _buildActionButton(
              icon: Icons.favorite_border_rounded,
              onTap: () => _moveToWishlist(cartNotifier, context),
              tooltip: 'Move to Wishlist',
            ),
            const SizedBox(width: 8),
            _buildActionButton(
              icon: Icons.delete_outline_rounded,
              onTap: () => _showRemoveConfirmation(cartNotifier, context),
              tooltip: 'Remove',
              isDelete: true,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuantityButton({
    required IconData icon,
    required VoidCallback onTap,
    bool isPrimary = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: isPrimary ? AppDesignSystem.warmGold : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 16,
          color: isPrimary ? Colors.black87 : AppDesignSystem.warmBrown,
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required VoidCallback onTap,
    required String tooltip,
    bool isDelete = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: (isDelete ? AppDesignSystem.error : AppDesignSystem.warmGold).withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 18,
            color: isDelete ? AppDesignSystem.error : AppDesignSystem.warmGold,
          ),
        ),
      ),
    );
  }

  void _handleDecreaseQuantity(
    CartNotifier cartNotifier,
    BuildContext context,
  ) {
    if (item.quantity <= 1) {
      _showRemoveConfirmation(cartNotifier, context);
    } else {
      cartNotifier.decreaseQuantity(item.productId);
    }
  }

  void _moveToWishlist(CartNotifier cartNotifier, BuildContext context) {
    cartNotifier.removeFromCart(item.productId);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Moved to Wishlist',
          style: AppDesignSystem.labelMedium.copyWith(color: Colors.white),
        ),
        backgroundColor: AppDesignSystem.warmBrown,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _showRemoveConfirmation(
    CartNotifier cartNotifier,
    BuildContext context,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close,
                        size: 18,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Are you sure?',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    cartNotifier.removeFromCart(item.productId);
                    Navigator.of(context).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: const Text(
                    'Remove',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    _moveToWishlist(cartNotifier, context);
                    Navigator.of(context).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey[200],
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: const Text(
                    'Move to Wishlist',
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  void _showEditItemSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return _EditItemSheet(item: item);
      },
    );
  }

  Color _getColorFromName(String colorName) {
    final name = colorName.toLowerCase();
    if (name.contains('black')) return Colors.black;
    if (name.contains('white')) return Colors.white;
    if (name.contains('grey') || name.contains('gray')) return Colors.grey;
    if (name.contains('blue')) return Colors.blue;
    if (name.contains('red')) return Colors.red;
    if (name.contains('green')) return Colors.green;
    if (name.contains('yellow')) return Colors.yellow;
    if (name.contains('pink')) return Colors.pink;
    if (name.contains('purple') || name.contains('violet')) {
      return Colors.purple;
    }
    if (name.contains('orange')) return Colors.orange;
    if (name.contains('brown')) return Colors.brown;
    return Colors.grey;
  }
}

/// Edit item sheet with real product data integration
class _EditItemSheet extends ConsumerStatefulWidget {
  final CartItem item;

  const _EditItemSheet({required this.item});

  @override
  ConsumerState<_EditItemSheet> createState() => _EditItemSheetState();
}

class _EditItemSheetState extends ConsumerState<_EditItemSheet> {
  late String selectedColor;
  late String selectedSize;
  int selectedQuantity = 1;
  Product? product;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    selectedColor = widget.item.color.isNotEmpty ? widget.item.color.first : '';
    selectedSize = '';
    selectedQuantity = widget.item.quantity;
    _fetchProductData();
  }

  Future<void> _fetchProductData() async {
    try {
      final apiService = ApiService();
      final products = await apiService.getProducts(limit: 100);
      final matchedProduct = products.firstWhere(
        (p) => p.id == widget.item.productId,
        orElse:
            () =>
                products.isNotEmpty ? products.first : _createFallbackProduct(),
      );
      if (mounted) {
        setState(() {
          product = matchedProduct;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Product _createFallbackProduct() {
    return Product(
      id: widget.item.productId,
      name: widget.item.name,
      description: widget.item.description,
      price: widget.item.price,
      category: widget.item.category,
      brand: widget.item.brand,
      images: widget.item.images,
      countInStock: widget.item.countInStock,
      rating: widget.item.rating,
      numReviews: widget.item.numReviews,
      manufacturer: widget.item.manufacturer,
      discount: widget.item.discount,
      reviews: [],
      thumbnailUrl: widget.item.imageUrl,
      isNewArrival: widget.item.isNew,
      isBestseller: false,
      isOnSale: widget.item.discount > 0,
      status: 'approved',
      sellerId: null,
      sellerPhone: null,
      rejectionReason: null,
      sku: null,
      createdAt: null,
      updatedAt: null,
      originalPrice: widget.item.price,
      sellerName: null,
      isVerifiedSeller: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Edit Item',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(Icons.close, size: 24, color: Colors.black),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Product images gallery
          if (isLoading)
            SizedBox(
              height: 120,
              child: Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.grey[400]!),
                ),
              ),
            )
          else
            SizedBox(
              height: 120,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount:
                    widget.item.images.isNotEmpty
                        ? widget.item.images.length
                        : 1,
                itemBuilder: (context, index) {
                  final imageUrl =
                      widget.item.images.isNotEmpty
                          ? widget.item.images[index]
                          : widget.item.imageUrl;
                  return Container(
                    width: 90,
                    height: 120,
                    margin: const EdgeInsets.only(right: 12),
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child:
                        imageUrl.isNotEmpty
                            ? ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                normalizeImageUrlForDisplay(imageUrl),
                                fit: BoxFit.cover,
                                cacheWidth: 200,
                                cacheHeight: 240,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    color: Colors.grey[200],
                                    child: const Icon(
                                      Icons.image,
                                      color: Colors.grey,
                                      size: 30,
                                    ),
                                  );
                                },
                              ),
                            )
                            : const Icon(
                              Icons.image,
                              color: Colors.grey,
                              size: 30,
                            ),
                  );
                },
              ),
            ),
          const SizedBox(height: 24),

          // Product info
          Text(
            widget.item.name,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              PriceDisplay(
                widget.item.price,
                sourceCurrency: widget.item.currency,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                ),
              ),
              const SizedBox(width: 8),
              if (widget.item.discount > 0)
                PriceDisplay(
                  widget.item.price / (1 - (widget.item.discount / 100)),
                  sourceCurrency: widget.item.currency,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),

          // Color selection
          if (widget.item.color.isNotEmpty) ...[
            Text(
              'Color: ${selectedColor.isNotEmpty ? selectedColor : 'Select'}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              children:
                  widget.item.color.map((color) {
                    final isSelected = selectedColor == color;
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          selectedColor = color;
                        });
                      },
                      child: Tooltip(
                        message: color,
                        child: Container(
                          width: 45,
                          height: 45,
                          decoration: BoxDecoration(
                            color: _getColorFromName(color),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color:
                                  isSelected ? Colors.black : Colors.grey[300]!,
                              width: isSelected ? 3 : 1,
                            ),
                          ),
                          child:
                              isSelected
                                  ? const Icon(
                                    Icons.check,
                                    color: Colors.white,
                                    size: 24,
                                  )
                                  : null,
                        ),
                      ),
                    );
                  }).toList(),
            ),
            const SizedBox(height: 24),
          ],

          // Quantity Selection
          const Text(
            'Quantity',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey[300]!),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.remove),
                  onPressed:
                      selectedQuantity > 1
                          ? () {
                            setState(() {
                              selectedQuantity--;
                            });
                          }
                          : null,
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    '$selectedQuantity',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed:
                      selectedQuantity < (product?.countInStock ?? 10)
                          ? () {
                            setState(() {
                              selectedQuantity++;
                            });
                          }
                          : null,
                ),
              ],
            ),
          ),

          const Spacer(),

          // Bottom buttons
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed:
                        selectedQuantity > 0
                            ? () {
                              final cartNotifier = ref.read(
                                cartProviderNotifier.notifier,
                              );
                              final updatedItem = widget.item.copyWith(
                                color: [selectedColor],
                                quantity: selectedQuantity,
                              );
                              cartNotifier.removeFromCart(
                                widget.item.productId,
                              );
                              cartNotifier.addToCart(updatedItem);
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Item updated successfully'),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            }
                            : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          selectedQuantity > 0
                              ? Colors.black
                              : Colors.grey[300],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                    child: Text(
                      'Update item',
                      style: TextStyle(
                        color:
                            selectedQuantity > 0
                                ? Colors.white
                                : Colors.grey[600],
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              SizedBox(
                width: 50,
                height: 50,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.grey),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                  child: const Icon(Icons.close, color: Colors.black, size: 24),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Color _getColorFromName(String colorName) {
    final name = colorName.toLowerCase();
    if (name.contains('black')) return Colors.black;
    if (name.contains('white')) return Colors.white;
    if (name.contains('grey') || name.contains('gray')) return Colors.grey;
    if (name.contains('blue')) return Colors.blue;
    if (name.contains('red')) return Colors.red;
    if (name.contains('green')) return Colors.green;
    if (name.contains('yellow')) return Colors.yellow;
    if (name.contains('pink')) return Colors.pink;
    if (name.contains('purple') || name.contains('violet')) {
      return Colors.purple;
    }
    if (name.contains('orange')) return Colors.orange;
    if (name.contains('brown')) return Colors.brown;
    if (name.contains('cyan')) return Colors.cyan;
    if (name.contains('amber')) return Colors.amber;
    return Colors.grey;
  }
}
