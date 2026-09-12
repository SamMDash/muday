import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/services/api/api_service.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/shared/widgets/price_display.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';

/// Reusable bottom sheet for selecting product specifications before adding to cart
/// Shows size, color, and quantity selectors with product images
class AddToCartBottomSheet extends ConsumerStatefulWidget {
  final dynamic product;
  final String currency; // Currency code for the product price

  const AddToCartBottomSheet({
    required this.product,
    this.currency = 'ETB',
    super.key,
  });

  /// Show the bottom sheet
  static Future<void> show(
    BuildContext context,
    dynamic product, {
    String currency = 'ETB',
  }) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return AddToCartBottomSheet(product: product, currency: currency);
      },
    );
  }

  @override
  ConsumerState<AddToCartBottomSheet> createState() =>
      _AddToCartBottomSheetState();
}

class _AddToCartBottomSheetState extends ConsumerState<AddToCartBottomSheet> {
  String selectedColor = '';
  String selectedSize = '';
  int selectedQuantity = 1;
  Product? fullProduct;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchProductData();
  }

  Future<void> _fetchProductData() async {
    try {
      final apiService = ApiService();
      final products = await apiService.getProducts(limit: 100);
      final id = widget.product.id ?? widget.product.productId;
      final matchedProduct = products.firstWhere(
        (p) => p.id == id,
        orElse: () => _convertToProduct(widget.product),
      );
      if (mounted) {
        setState(() {
          fullProduct = matchedProduct;
          // Pre-select first available options
          if (fullProduct!.variantColors.isNotEmpty) {
            selectedColor = fullProduct!.variantColors.first;
          }
          if (fullProduct!.variantSizes.isNotEmpty) {
            selectedSize = fullProduct!.variantSizes.first;
          }
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          fullProduct = _convertToProduct(widget.product);
          if (fullProduct!.variantColors.isNotEmpty) {
            selectedColor = fullProduct!.variantColors.first;
          }
          if (fullProduct!.variantSizes.isNotEmpty) {
            selectedSize = fullProduct!.variantSizes.first;
          }
          isLoading = false;
        });
      }
    }
  }

  Product _convertToProduct(dynamic prod) {
    return Product(
      id: prod.id ?? prod.productId ?? '',
      name: prod.name ?? '',
      description: prod.description ?? '',
      price:
          (prod.price ?? 0.0) is int
              ? (prod.price as int).toDouble()
              : prod.price ?? 0.0,
      category: prod.category ?? '',
      brand: prod.brand ?? '',
      colors: prod.colors ?? prod.color ?? [],
      sizes: prod.sizes ?? [],
      images: prod.images ?? [],
      countInStock: prod.countInStock ?? 0,
      rating:
          (prod.rating ?? 0.0) is int
              ? (prod.rating as int).toDouble()
              : prod.rating ?? 0.0,
      numReviews: prod.numReviews ?? 0,
      material: prod.material ?? '',
      style: '',
      occasion: [],
      tags: [],
      discount:
          (prod.discount ?? 0.0) is int
              ? (prod.discount as int).toDouble()
              : prod.discount ?? 0.0,
      specifications: [],
      reviews: [],
      thumbnailUrl:
          prod.imageUrl ??
          (prod.images?.isNotEmpty == true ? prod.images[0] : ''),
      isNewArrival: prod.isNew ?? false,
      isBestseller: false,
      isOnSale: (prod.discount ?? 0.0) > 0,
      selectedColor: '',
      selectedSize: '',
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
      originalPrice:
          (prod.price ?? 0.0) is int
              ? (prod.price as int).toDouble()
              : prod.price ?? 0.0,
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
                'Select Options',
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
                    fullProduct?.images.isNotEmpty == true
                        ? fullProduct!.images.length
                        : 1,
                itemBuilder: (context, index) {
                  final imageUrl =
                      fullProduct?.images.isNotEmpty == true
                          ? fullProduct!.images[index]
                          : fullProduct?.thumbnailUrl ?? '';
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
            fullProduct?.name ?? widget.product.name ?? '',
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
                fullProduct?.price ?? widget.product.price ?? 0.0,
                sourceCurrency: widget.currency,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                ),
              ),
              const SizedBox(width: 8),
              if ((fullProduct?.discount ?? widget.product.discount ?? 0.0) > 0)
                PriceDisplay(
                  (fullProduct?.price ?? widget.product.price ?? 0.0) /
                      (1 -
                          ((fullProduct?.discount ??
                                  widget.product.discount ??
                                  0.0) /
                              100)),
                  sourceCurrency: widget.currency,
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
          if (fullProduct?.variantColors.isNotEmpty == true) ...[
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
                  (fullProduct?.variantColors ?? []).map((color) {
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
          if (fullProduct?.variantSizes.isNotEmpty == true) ...[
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
                  (fullProduct?.variantSizes ?? []).map((size) {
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
                      selectedQuantity < (fullProduct?.countInStock ?? 10)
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
                        _canAddToCart()
                            ? () {
                              _addToCart();
                            }
                            : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          _canAddToCart() ? Colors.black : Colors.grey[300],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                    child: Text(
                      'Add to Cart',
                      style: TextStyle(
                        color:
                            _canAddToCart() ? Colors.white : Colors.grey[600],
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

  bool _canAddToCart() {
    // If product has variants, require selections
    if (fullProduct?.variantColors.isNotEmpty == true &&
        selectedColor.isEmpty) {
      return false;
    }
    if (fullProduct?.variantSizes.isNotEmpty == true && selectedSize.isEmpty) {
      return false;
    }
    return true;
  }

  void _addToCart() {
    final cartNotifier = ref.read(cartProviderNotifier.notifier);
    final prod = fullProduct ?? _convertToProduct(widget.product);

    final cartItem = CartItem(
      id: prod.id,
      productId: prod.id,
      name: prod.name,
      price: prod.price,
      quantity: selectedQuantity,
      imageUrl:
          prod.images.isNotEmpty ? prod.images[0] : (prod.thumbnailUrl ?? ''),
      description: prod.description,
      category: prod.category,
      color: selectedColor.isNotEmpty ? [selectedColor] : prod.colors,
      images: prod.images,
      brand: prod.brand,
      countInStock: prod.countInStock,
      numReviews: prod.numReviews,
      rating: prod.rating,
      material: selectedSize,
      discount: prod.discount ?? 0.0,
      isNew: prod.isNewArrival,
    );

    cartNotifier.addToCart(cartItem);
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Added to cart'),
        duration: Duration(seconds: 2),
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
