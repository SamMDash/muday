import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                _buildProductInfo(),
                const SizedBox(height: 8),
                _buildSizeColorSelector(context),
                const SizedBox(height: 12),
                _buildQuantityAndActions(cartNotifier, context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductImage() {
    return RepaintBoundary(
      child: Container(
        width: 100,
        height: 120,
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(8),
        ),
        child:
            item.imageUrl.isNotEmpty
                ? ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    normalizeImageUrlForDisplay(item.imageUrl),
                    fit: BoxFit.cover,
                    cacheWidth: 200,
                    cacheHeight: 240,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: Colors.grey[200],
                        child: const Icon(
                          Icons.image,
                          color: Colors.grey,
                          size: 40,
                        ),
                      );
                    },
                  ),
                )
                : const Icon(Icons.image, color: Colors.grey, size: 40),
      ),
    );
  }

  Widget _buildProductInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.name,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            PriceDisplay(
              item.price,
              sourceCurrency: item.currency,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 8),
            if (item.discount > 0)
              PriceDisplay(
                item.price / (1 - (item.discount / 100)),
                sourceCurrency: item.currency,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                  decoration: TextDecoration.lineThrough,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildSizeColorSelector(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        GestureDetector(
          onTap: () => _showEditItemSheet(context),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey[300]!),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.material.isNotEmpty ? item.material : '-',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.keyboard_arrow_down,
                  size: 16,
                  color: Colors.grey[600],
                ),
              ],
            ),
          ),
        ),
        GestureDetector(
          onTap: () => _showEditItemSheet(context),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey[300]!),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color:
                        item.color.isNotEmpty
                            ? _getColorFromName(item.color.first)
                            : Colors.grey[300],
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey[500]!, width: 1),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  item.color.isNotEmpty ? item.color.first : '-',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.black,
                  ),
                ),
              ],
            ),
          ),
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
        Row(
          children: [
            _buildQuantityButton(
              icon: Icons.remove,
              onTap: () => _handleDecreaseQuantity(cartNotifier, context),
            ),
            const SizedBox(width: 16),
            Text(
              '${item.quantity}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(width: 16),
            _buildQuantityButton(
              icon: Icons.add,
              onTap: () => cartNotifier.increaseQuantity(item.productId),
            ),
          ],
        ),
        GestureDetector(
          onTap: () => _moveToWishlist(cartNotifier, context),
          child: Row(
            children: [
              const Text(
                'Move to Wishlist',
                style: TextStyle(fontSize: 14, color: Colors.black87),
              ),
              const SizedBox(width: 4),
              Icon(Icons.favorite_border, size: 18, color: Colors.grey[600]),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuantityButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey[300]!),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(icon, size: 16),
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
      const SnackBar(
        content: Text('Item moved to wishlist'),
        duration: Duration(seconds: 2),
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
    selectedSize = widget.item.material;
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
          if (product!.variantColors.isNotEmpty && selectedColor.isEmpty) {
            selectedColor = product!.variantColors.first;
          }
          if (product!.variantSizes.isNotEmpty && selectedSize.isEmpty) {
            selectedSize = product!.variantSizes.first;
          }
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
      colors: widget.item.color,
      sizes: [],
      images: widget.item.images,
      countInStock: widget.item.countInStock,
      rating: widget.item.rating,
      numReviews: widget.item.numReviews,
      material: widget.item.material,
      style: '',
      occasion: [],
      tags: [],
      discount: widget.item.discount,
      specifications: [],
      reviews: [],
      thumbnailUrl: widget.item.imageUrl,
      isNewArrival: widget.item.isNew,
      isBestseller: false,
      isOnSale: widget.item.discount > 0,
      selectedColor: selectedColor,
      selectedSize: selectedSize,
      status: 'approved',
      sellerId: null,
      sellerPhone: null,
      rejectionReason: null,
      sku: null,
      metaDescription: null,
      keywords: [],
      slug: null,
      createdAt: null,
      updatedAt: null,
      careInstructions: [],
      features: [],
      originalPrice: widget.item.price,
      variants: [],
      hasWarranty: false,
      isFreeShipping: false,
      isFastDelivery: false,
      sellerName: null,
      isVerifiedSeller: false,
      sellerRating: 0,
      sellerReviewCount: 0,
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
          if (product?.variantColors.isNotEmpty ?? false) ...[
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
                  (product?.variantColors ?? []).map((color) {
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

          // Size selection
          if (product?.variantSizes.isNotEmpty ?? false) ...[
            const Text(
              'Size',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children:
                  (product?.variantSizes ?? []).map((size) {
                    final isSelected = selectedSize == size;
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          selectedSize = size;
                        });
                      },
                      child: Container(
                        width: 60,
                        height: 50,
                        decoration: BoxDecoration(
                          color: isSelected ? Colors.black : Colors.white,
                          border: Border.all(
                            color:
                                isSelected ? Colors.black : Colors.grey[300]!,
                            width: isSelected ? 2 : 1,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            size,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: isSelected ? Colors.white : Colors.black,
                            ),
                          ),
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
                        selectedColor.isNotEmpty && selectedSize.isNotEmpty
                            ? () {
                              final cartNotifier = ref.read(
                                cartProviderNotifier.notifier,
                              );
                              final updatedItem = widget.item.copyWith(
                                color: [selectedColor],
                                material: selectedSize,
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
                          selectedColor.isNotEmpty && selectedSize.isNotEmpty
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
                            selectedColor.isNotEmpty && selectedSize.isNotEmpty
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
