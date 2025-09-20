import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/shared/widgets/added_to_bag_sheet.dart';
import 'package:zemen/features/shell/presentation/providers/navigation_provider.dart';

/// Simple product card for cart tabs (Favorites, Add-ons, Recommended)
/// Displays product image, name, price, and add to bag button
class SimpleProductCard extends ConsumerWidget {
  final String name;
  final double price;
  final double? originalPrice;
  final String? imageUrl;
  final VoidCallback? onTap;
  final VoidCallback? onAddToBag;

  const SimpleProductCard({
    super.key,
    required this.name,
    required this.price,
    this.originalPrice,
    this.imageUrl,
    this.onTap,
    this.onAddToBag,
  });
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasDiscount = originalPrice != null && originalPrice! > price;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Adjust sizes based on card width for responsive design
        final cardWidth = constraints.maxWidth;
        final isSmallCard = cardWidth < 120; // Small card threshold

        final nameFontSize = isSmallCard ? 11.0 : 13.0;
        final priceFontSize = isSmallCard ? 12.0 : 14.0;
        final originalPriceFontSize = isSmallCard ? 10.0 : 12.0;
        final padding = isSmallCard ? 8.0 : 12.0;
        final buttonSize = isSmallCard ? 28.0 : 32.0;
        final buttonIconSize = isSmallCard ? 14.0 : 18.0;

        return GestureDetector(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product image with add to bag button
                Expanded(
                  flex: 5,
                  child: _buildProductImage(
                    context,
                    ref,
                    buttonSize,
                    buttonIconSize,
                  ),
                ),

                // Product details
                Expanded(
                  flex: 2,
                  child: _buildProductDetails(
                    hasDiscount,
                    nameFontSize,
                    priceFontSize,
                    originalPriceFontSize,
                    padding,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildProductImage(
    BuildContext context,
    WidgetRef ref,
    double buttonSize,
    double buttonIconSize,
  ) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
      ),
      child: Stack(
        children: [
          // Product image
          if (imageUrl != null && imageUrl!.isNotEmpty)
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12),
              ),
              child: Image.network(
                imageUrl!,
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return _buildPlaceholderImage();
                },
              ),
            )
          else
            _buildPlaceholderImage(),

          // Add to bag button (positioned at bottom right)
          Positioned(
            bottom: 8,
            right: 8,
            child: GestureDetector(
              onTap: () {
                // Call the original callback
                onAddToBag?.call();

                // Show the added to bag sheet
                AddedToBagSheet.show(
                  context,
                  productName: name,
                  price: price,
                  originalPrice: originalPrice,
                  imageUrl: imageUrl,
                  cartItemCount: 1, // Default to 1 for now
                  onViewBag: () {
                    // Navigate to cart screen (index 2 in the shell)
                    ref
                        .read(navigationStateProvider.notifier)
                        .setSelectedTab(2);
                  },
                );
              },
              child: Container(
                width: buttonSize,
                height: buttonSize,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.add,
                  color: Colors.black,
                  size: buttonIconSize,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholderImage() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
      ),
      child: Icon(Icons.image_outlined, color: Colors.grey[400], size: 40),
    );
  }

  Widget _buildProductDetails(
    bool hasDiscount,
    double nameFontSize,
    double priceFontSize,
    double originalPriceFontSize,
    double padding,
  ) {
    return Padding(
      padding: EdgeInsets.all(padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Product name
          Text(
            name,
            style: TextStyle(
              fontSize: nameFontSize,
              fontWeight: FontWeight.w500,
              color: Colors.black87,
              height: 1.2,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),

          const SizedBox(height: 4),
          // Price information
          Row(
            children: [
              // Current price
              Text(
                'KYD \$${price.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: priceFontSize,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                ),
              ),

              // Original price (if discounted)
              if (hasDiscount) ...[
                const SizedBox(width: 6),
                Text(
                  'KYD \$${originalPrice!.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: originalPriceFontSize,
                    color: Colors.grey[600],
                    decoration: TextDecoration.lineThrough,
                    decorationColor: Colors.grey[600],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
