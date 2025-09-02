import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'cart_validation_widgets.dart';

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
                _buildSizeColorSelector(),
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
    return Container(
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
                  item.imageUrl,
                  fit: BoxFit.cover,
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
    );
  }

  Widget _buildProductInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Product name
        Text(
          item.name,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 4),

        // Price info
        Row(
          children: [
            Text(
              'KYD ${item.price.toStringAsFixed(2)}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 8),
            if (item.price < 20) // Mock original price for discount
              Text(
                'KYD ${(item.price * 1.4).toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                  decoration: TextDecoration.lineThrough,
                ),
              ),
          ],
        ),

        // Nova Deals badge (for discounted items)
        if (item.price < 10)
          Container(
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.red[800],
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text(
              'Nova Deals Starting at \$3',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

        // Stock indicator
        const SizedBox(height: 4),
        StockIndicatorWidget(
          stock: item.countInStock,
          requestedQuantity: item.quantity,
        ),
      ],
    );
  }

  Widget _buildSizeColorSelector() {
    return Builder(
      builder: (context) {
        return GestureDetector(
          onTap: () => _showEditItemSheet(context),
          child: Row(
            children: [
              // Size selector
              Text(
                'Size: ',
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.material.isNotEmpty ? item.material : 'M',
                      style: const TextStyle(fontSize: 12),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.keyboard_arrow_down, size: 16),
                  ],
                ),
              ),

              // Color selector (if available)
              if (item.color.isNotEmpty) ...[
                const SizedBox(width: 16),
                Text(
                  'Color: ',
                  style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                ),
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: _getColorFromName(item.color.first),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.keyboard_arrow_down, size: 16),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildQuantityAndActions(
    CartNotifier cartNotifier,
    BuildContext context,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Quantity controls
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
              onTap: () => cartNotifier.increaseQuantity(item.id),
            ),
          ],
        ),

        // Move to wishlist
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
      cartNotifier.decreaseQuantity(item.id);
    }
  }

  void _moveToWishlist(CartNotifier cartNotifier, BuildContext context) {
    cartNotifier.removeFromCart(item.id);
    // Add to wishlist logic here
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
              // Close button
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

              // Confirmation text
              const Text(
                'Are you sure?',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                ),
              ),

              const SizedBox(height: 32),

              // Remove button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    cartNotifier.removeFromCart(item.id);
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

              // Move to Wishlist button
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
    switch (colorName.toLowerCase()) {
      case 'black':
        return Colors.black;
      case 'white':
        return Colors.white;
      case 'grey':
      case 'gray':
        return Colors.grey;
      case 'blue':
        return Colors.blue;
      case 'red':
        return Colors.red;
      case 'green':
        return Colors.green;
      case 'charcoal':
        return Colors.grey[800]!;
      default:
        return Colors.grey;
    }
  }
}

/// Edit Item bottom sheet widget
class _EditItemSheet extends StatefulWidget {
  final CartItem item;

  const _EditItemSheet({required this.item});

  @override
  State<_EditItemSheet> createState() => _EditItemSheetState();
}

class _EditItemSheetState extends State<_EditItemSheet> {
  String selectedColor = 'White';
  String selectedSize = 'M';

  // Available colors and sizes
  final List<Map<String, dynamic>> availableColors = [
    {'name': 'White', 'color': Colors.white},
    {'name': 'Yellow', 'color': Colors.yellow},
    {'name': 'Green', 'color': Colors.green},
    {'name': 'Blue', 'color': Colors.blue},
    {'name': 'Pink', 'color': Colors.pink},
    {'name': 'Red', 'color': Colors.red},
    {'name': 'Black', 'color': Colors.black},
  ];

  final List<String> availableSizes = ['XS', 'S', 'M', 'L', 'XL', '1X'];

  @override
  void initState() {
    super.initState();
    selectedColor =
        widget.item.color.isNotEmpty ? widget.item.color.first : 'White';
    selectedSize = widget.item.material.isNotEmpty ? widget.item.material : 'M';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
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
          SizedBox(
            height: 120,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: 4, // Mock 4 product images
              itemBuilder: (context, index) {
                return Container(
                  width: 90,
                  height: 120,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child:
                      widget.item.imageUrl.isNotEmpty
                          ? ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              widget.item.imageUrl,
                              fit: BoxFit.cover,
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
              Text(
                'KYD \$${widget.item.price.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.red,
                ),
              ),
              const SizedBox(width: 8),
              if (widget.item.price < 20)
                Text(
                  'KYD \$${(widget.item.price * 1.4).toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
            ],
          ),

          const SizedBox(height: 8),

          GestureDetector(
            onTap: () {
              // Navigate to full product details
            },
            child: const Text(
              'See full details',
              style: TextStyle(
                fontSize: 14,
                color: Colors.blue,
                decoration: TextDecoration.underline,
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Color selection
          Text(
            selectedColor,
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
                availableColors.map((colorData) {
                  final isSelected = selectedColor == colorData['name'];
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        selectedColor = colorData['name'];
                      });
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: colorData['color'],
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? Colors.black : Colors.grey[300]!,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child:
                          isSelected
                              ? Icon(
                                Icons.check,
                                color:
                                    colorData['color'] == Colors.white ||
                                            colorData['color'] == Colors.yellow
                                        ? Colors.black
                                        : Colors.white,
                                size: 20,
                              )
                              : null,
                    ),
                  );
                }).toList(),
          ),

          const SizedBox(height: 24),

          // Size selection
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
                availableSizes.map((size) {
                  final isSelected = selectedSize == size;
                  final isDisabled =
                      size == 'XS' || size == 'S'; // Mock disabled sizes

                  return GestureDetector(
                    onTap:
                        isDisabled
                            ? null
                            : () {
                              setState(() {
                                selectedSize = size;
                              });
                            },
                    child: Container(
                      width: 60,
                      height: 50,
                      decoration: BoxDecoration(
                        color:
                            isDisabled
                                ? Colors.grey[100]
                                : (isSelected ? Colors.black : Colors.white),
                        border: Border.all(
                          color:
                              isDisabled
                                  ? Colors.grey[300]!
                                  : (isSelected
                                      ? Colors.black
                                      : Colors.grey[300]!),
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Stack(
                        children: [
                          Center(
                            child: Text(
                              size,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color:
                                    isDisabled
                                        ? Colors.grey[400]
                                        : (isSelected
                                            ? Colors.white
                                            : Colors.black),
                              ),
                            ),
                          ),
                          if (isDisabled)
                            Positioned.fill(
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: CustomPaint(
                                  painter: _DiagonalLinePainter(),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
          ),

          const Spacer(),

          // Bottom buttons
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: OutlinedButton(
                    onPressed: () {
                      // Update item logic
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Item updated'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.grey),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                    child: const Text(
                      'Update item',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 16),

              // Wishlist button
              GestureDetector(
                onTap: () {
                  // Add to wishlist logic
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Added to wishlist'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.favorite_border,
                    color: Colors.black,
                    size: 24,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

/// Custom painter for diagonal line on disabled size buttons
class _DiagonalLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..color = Colors.grey[400]!
          ..strokeWidth = 1;

    canvas.drawLine(Offset(0, size.height), Offset(size.width, 0), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
