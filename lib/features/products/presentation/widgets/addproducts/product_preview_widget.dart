import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:zemen/core/design/app_design_system.dart';

/// Product preview widget showing how the product will appear in marketplace
///
/// Displays:
/// - Product images with carousel
/// - Product title and description
/// - Price with discount calculation
/// - Stock status indicator
/// - Rating skeleton (for consistency with marketplace UI)
class ProductPreviewWidget extends StatelessWidget {
  /// Product name to display
  final String productName;

  /// Product description to display
  final String productDescription;

  /// Base price (without discount)
  final double basePrice;

  /// Discount percentage (0-100)
  final double discountPercentage;

  /// Number of items in stock
  final int stockCount;

  /// Seller-declared availability state.
  final String availabilityStatus;

  /// List of product images
  final List<XFile> images;

  /// Whether to show in full page mode or compact mode
  final bool isFullScreen;

  /// Currency code (e.g., 'USD', 'ETB', 'EUR')
  final String currency;

  const ProductPreviewWidget({
    super.key,
    required this.productName,
    required this.productDescription,
    required this.basePrice,
    required this.discountPercentage,
    required this.stockCount,
    this.availabilityStatus = 'available',
    required this.images,
    this.isFullScreen = false,
    this.currency = 'ETB',
  });

  /// Calculate discount amount
  double get discountAmount => basePrice * (discountPercentage / 100);

  /// Calculate final price after discount
  double get finalPrice => basePrice - discountAmount;

  /// Format price with currency symbol
  String _formatPrice(double price) => '$currency ${price.toStringAsFixed(2)}';

  /// Get stock status text and color
  ({String text, Color color}) _getStockStatus() {
    if (availabilityStatus == 'sold') {
      return (text: 'Sold', color: AppDesignSystem.error);
    }
    if (availabilityStatus == 'out_of_stock') {
      return (text: 'Out of Stock', color: AppDesignSystem.error);
    }
    if (availabilityStatus == 'limited') {
      return (
        text: stockCount > 0 ? 'Limited · $stockCount available' : 'Limited quantity',
        color: AppDesignSystem.warningContainer,
      );
    }
    if (stockCount > 0 && stockCount < 5) {
      return (text: 'Low Stock', color: AppDesignSystem.warningContainer);
    }
    return (text: 'Available', color: AppDesignSystem.success);
  }

  @override
  Widget build(BuildContext context) {
    final stockStatus = _getStockStatus();
    final isMobile = MediaQuery.of(context).size.width < 600;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Product Images Section
          _buildImageCarousel(context, isMobile),

          // Product Details Section
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Stock Status Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: stockStatus.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    stockStatus.text,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: stockStatus.color,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Product Title
                Text(
                  productName.isEmpty ? 'Product Name' : productName,
                  style: AppDesignSystem.titleLarge.copyWith(height: 1.3, color: AppDesignSystem.heading),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),

                // Rating Skeleton (placeholder for marketplace consistency)
                Row(
                  children: [
                    Row(
                      children: List.generate(5, (index) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 2),
                          child: Icon(
                            Icons.star_outline,
                            size: 14,
                            color: AppDesignSystem.onSurfaceVariant,
                          ),
                        );
                      }),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'No reviews yet',
                      style: AppDesignSystem.bodySmall.copyWith(color: AppDesignSystem.onSurfaceVariant),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Price Section
                _buildPriceSection(),
                const SizedBox(height: 16),

                // Description
                if (productDescription.isNotEmpty) ...[
                  Text(
                    'Description',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    productDescription,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[700],
                      height: 1.5,
                    ),
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 16),
                ],

                // Add to Cart Button (disabled for preview)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppDesignSystem.primary,
                      disabledBackgroundColor: AppDesignSystem.surfaceContainer,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      availabilityStatus == 'sold'
                          ? 'Sold'
                          : availabilityStatus == 'out_of_stock'
                              ? 'Out of Stock'
                              : 'Preview Only',
                      style: TextStyle(
                        color:
                            AppDesignSystem.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'This is a preview. Settings can still be edited.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppDesignSystem.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Build image carousel with navigation
  Widget _buildImageCarousel(BuildContext context, bool isMobile) {
    if (images.isEmpty) {
      return Container(
        width: double.infinity,
        height: isMobile ? 300 : 400,
        color: AppDesignSystem.surfaceContainer,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.image_not_supported_outlined,
              size: 48,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 12),
            Text(
              'No images added yet',
              style: TextStyle(color: AppDesignSystem.onSurfaceVariant, fontSize: 14),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      height: isMobile ? 300 : 400,
      color: AppDesignSystem.surface,
      child: PageView.builder(
        itemCount: images.length,
        itemBuilder: (context, index) {
          return Image.file(File(images[index].path), fit: BoxFit.cover);
        },
      ),
    );
  }

  /// Build price section with discount display
  Widget _buildPriceSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (discountPercentage > 0) ...[
              Text(
                _formatPrice(basePrice),
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                  decoration: TextDecoration.lineThrough,
                  decorationColor: Colors.grey[400],
                ),
              ),
              const SizedBox(width: 8),
            ],
            Text(
              _formatPrice(finalPrice),
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppDesignSystem.heading,
              ),
            ),
            if (discountPercentage > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppDesignSystem.error.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '-${discountPercentage.toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppDesignSystem.error,
                  ),
                ),
              ),
            ],
          ],
        ),
        if (discountPercentage > 0) ...[
          const SizedBox(height: 4),
          Text(
            'You save ${_formatPrice(discountAmount)}',
            style: TextStyle(
              fontSize: 12,
              color: AppDesignSystem.success,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }

}
