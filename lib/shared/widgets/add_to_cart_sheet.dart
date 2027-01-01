import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/services/api/api_service.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/auth/presentation/widgets/registration_fee_modal_sheet.dart';
import 'package:zemen/shared/widgets/price_display.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/design/muday_glass_surface.dart';
import 'package:zemen/shared/utils/app_snackbar.dart';

/// Reusable bottom sheet for selecting quantity before adding to cart.
class AddToCartBottomSheet extends ConsumerStatefulWidget {
  final dynamic product;
  final String currency;

  const AddToCartBottomSheet({
    required this.product,
    this.currency = 'ETB',
    super.key,
  });

  static Future<void> show(
    BuildContext context,
    dynamic product, {
    String currency = 'ETB',
  }) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 540),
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
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          fullProduct = _convertToProduct(widget.product);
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
      price: (prod.price ?? 0.0) is int
          ? (prod.price as int).toDouble()
          : prod.price ?? 0.0,
      category: prod.category ?? '',
      brand: prod.brand ?? '',
      images: prod.images ?? [],
      countInStock: prod.countInStock ?? -1,
      availabilityStatus: prod.availabilityStatus ??
          ((prod.countInStock == null || prod.countInStock! > 0) ? 'available' : 'out_of_stock'),
      rating: (prod.rating ?? 0.0) is int
          ? (prod.rating as int).toDouble()
          : prod.rating ?? 0.0,
      numReviews: prod.numReviews ?? 0,
      manufacturer: (prod.manufacturer ?? '') is String
          ? prod.manufacturer ?? ''
          : '',
      discount: (prod.discount ?? 0.0) is int
          ? (prod.discount as int).toDouble()
          : prod.discount ?? 0.0,
      reviews: [],
      thumbnailUrl: prod.imageUrl ??
          (prod.images?.isNotEmpty == true ? prod.images[0] : ''),
      isNewArrival: prod.isNew ?? false,
      isBestseller: false,
      isOnSale: (prod.discount ?? 0.0) > 0,
      status: 'approved',
      sellerId: null,
      sellerPhone: null,
      rejectionReason: null,
      sku: null,
      createdAt: null,
      updatedAt: null,
      originalPrice: (prod.price ?? 0.0) is int
          ? (prod.price as int).toDouble()
          : prod.price ?? 0.0,
      sellerName: null,
      isVerifiedSeller: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authServiceProvider);

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.9,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: MudayGlassSurface(
          borderRadius: 0,
          blur: 16,
          padding: const EdgeInsets.all(24),
          child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Add to Cart',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppDesignSystem.onSurface,
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Icon(Icons.close, size: 24, color: AppDesignSystem.onSurface),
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
                  valueColor: AlwaysStoppedAnimation<Color>(AppDesignSystem.onSurfaceSecondary),
                ),
              ),
            )
          else
            SizedBox(
              height: 120,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: fullProduct?.images.isNotEmpty == true
                    ? fullProduct!.images.length
                    : 1,
                itemBuilder: (context, index) {
                  final imageUrl = fullProduct?.images.isNotEmpty == true
                      ? fullProduct!.images[index]
                      : fullProduct?.thumbnailUrl ?? '';
                  return Container(
                    width: 90,
                    height: 120,
                    margin: const EdgeInsets.only(right: 12),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.surfaceVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: imageUrl.isNotEmpty
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              normalizeImageUrlForDisplay(imageUrl),
                              fit: BoxFit.cover,
                              cacheWidth: 200,
                              cacheHeight: 240,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  color: AppDesignSystem.surfaceVariant,
                                  child: Icon(
                                    Icons.image,
                                    color: AppDesignSystem.onSurfaceSecondary,
                                    size: 30,
                                  ),
                                );
                              },
                            ),
                          )
                        : Icon(
                            Icons.image,
                            color: AppDesignSystem.onSurfaceSecondary,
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
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: AppDesignSystem.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              PriceDisplay(
                fullProduct?.price ?? widget.product.price ?? 0.0,
                sourceCurrency: widget.currency,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppDesignSystem.onSurface,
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
                    color: AppDesignSystem.onSurfaceSecondary,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),

          // Quantity selector
          Text(
            'Quantity',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: AppDesignSystem.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: AppDesignSystem.border),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(Icons.remove),
                  onPressed: selectedQuantity > 1
                      ? () => setState(() => selectedQuantity--)
                      : null,
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    '$selectedQuantity',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.add),
                  onPressed: selectedQuantity < _maxSelectableQuantity
                      ? () => setState(() => selectedQuantity++)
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
                    onPressed: _canAddToCart()
                        ? () async {
                            if (authState.hasLimitedAccess || authState.pendingRegistrationFee) {
                              showRegistrationFeeModalSheet(context);
                              return;
                            }
                            await _addToCart();
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          _canAddToCart() ? AppDesignSystem.primary : AppDesignSystem.border,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                    child: Text(
                      'Add to Cart',
                      style: TextStyle(
                        color: _canAddToCart() ? AppDesignSystem.onPrimary : AppDesignSystem.onSurfaceSecondary,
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
                    side: BorderSide(color: AppDesignSystem.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                  child: Icon(Icons.close, color: AppDesignSystem.onSurface, size: 24),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ],
        ),
        ),
      ),
    );
  }

  int get _maxSelectableQuantity {
    final stock = fullProduct?.countInStock ?? -1;
    return stock > 0 ? stock : 99;
  }

  bool _canAddToCart() {
    return selectedQuantity > 0 && (fullProduct?.isInStock ?? false);
  }

  Future<void> _addToCart() async {
    final authState = ref.read(authServiceProvider);
    if (authState.hasLimitedAccess || authState.pendingRegistrationFee) {
      showRegistrationFeeModalSheet(context);
      return;
    }

    final cartNotifier = ref.read(cartProviderNotifier.notifier);
    final prod = fullProduct ?? _convertToProduct(widget.product);

    final cartItem = CartItem(
      id: prod.id,
      productId: prod.id,
      name: prod.name,
      price: prod.price,
      quantity: selectedQuantity,
      imageUrl: prod.images.isNotEmpty ? prod.images[0] : (prod.thumbnailUrl ?? ''),
      description: prod.description,
      category: prod.category,
      color: const <String>[],
      images: prod.images,
      brand: prod.brand,
      countInStock: prod.countInStock,
      numReviews: prod.numReviews,
      rating: prod.rating,
      manufacturer: fullProduct?.manufacturer ?? '',
      discount: prod.discount ?? 0.0,
      isNew: prod.isNewArrival,
    );

    final added = await cartNotifier.addToCart(cartItem);
    if (!mounted) return;
    if (!added) {
      AppSnackBar.show(
        context,
        message: 'This listing is no longer available. It has not been added.',
        backgroundColor: AppDesignSystem.error,
        duration: const Duration(seconds: 3),
      );
      return;
    }
    Navigator.pop(context);
    AppSnackBar.show(
      context,
      message: 'Added to your selection',
      duration: const Duration(seconds: 2),
    );
  }
}
