import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:zemen/core/design/app_design_system.dart';

/// Product preview widget showing how the product will appear in marketplace
///
/// Displays:
/// - Product images with carousel
/// - Product title and description
/// - Price with discount calculation
/// - Available variants selector
/// - Stock status indicator
/// - Rating skeleton (for consistency with marketplace UI)
class ProductPreviewWidget extends ConsumerWidget {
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

  /// List of product images
  final List<XFile> images;

  /// Available variants with their details
  final List<Map<String, dynamic>> variants;

  /// Currently selected variant ID
  final String? selectedVariantId;

  /// Callback when variant selection changes
  final ValueChanged<String>? onVariantChanged;

  /// Whether to show in full page mode or compact mode
  final bool isFullScreen;

  const ProductPreviewWidget({
    super.key,
    required this.productName,
    required this.productDescription,
    required this.basePrice,
    required this.discountPercentage,
    required this.stockCount,
    required this.images,
    this.variants = const [],
    this.selectedVariantId,
    this.onVariantChanged,
    this.isFullScreen = false,
  });

  /// Calculate discount amount
  double get discountAmount => basePrice * (discountPercentage / 100);

  /// Calculate final price after discount
  double get finalPrice => basePrice - discountAmount;

  /// Format price with currency symbol
  String _formatPrice(double price) => '\$${price.toStringAsFixed(2)}';

  /// Get stock status text and color
  ({String text, Color color}) _getStockStatus() {
    if (stockCount == 0) {
      return (text: 'Out of Stock', color: AppDesignSystem.error);
    } else if (stockCount < 5) {
      return (text: 'Low Stock', color: AppDesignSystem.warningContainer);
    } else {
      return (text: 'In Stock', color: AppDesignSystem.success);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    height: 1.3,
                  ),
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
                            color: Colors.grey[400],
                          ),
                        );
                      }),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'No reviews yet',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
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

                // Variants Section
                if (variants.isNotEmpty) ...[
                  _buildVariantsSection(),
                  const SizedBox(height: 16),
                ],

                // Add to Cart Button (disabled for preview)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: stockCount == 0 ? null : () {},
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppDesignSystem.primary,
                      disabledBackgroundColor: Colors.grey[300],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      stockCount == 0 ? 'Out of Stock' : 'Add to Cart',
                      style: TextStyle(
                        color:
                            stockCount == 0 ? Colors.grey[600] : Colors.white,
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
                    color: Colors.grey[600],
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
        color: Colors.grey[200],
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
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      height: isMobile ? 300 : 400,
      color: Colors.grey[100],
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
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black,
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

  /// Build variants section showing available options
  Widget _buildVariantsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Available Options',
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children:
              variants.map((variant) {
                final variantId = variant['id'] as String?;
                final isSelected = selectedVariantId == variantId;

                return GestureDetector(
                  onTap:
                      variantId != null
                          ? () => onVariantChanged?.call(variantId)
                          : null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color:
                            isSelected
                                ? AppDesignSystem.primary
                                : Colors.grey[300]!,
                        width: isSelected ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(8),
                      color:
                          isSelected
                              ? AppDesignSystem.surfaceContainer
                              : Colors.white,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Color swatch if available
                        if (variant['color'] != null) ...[
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: variant['color'] as Color,
                              border: Border.all(
                                color: Colors.grey[400]!,
                                width: 1,
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(height: 4),
                        ],
                        // Variant details
                        Text(
                          _buildVariantLabel(variant),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                isSelected ? FontWeight.w600 : FontWeight.w500,
                            color:
                                isSelected
                                    ? AppDesignSystem.primary
                                    : Colors.grey[800],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
        ),
      ],
    );
  }

  /// Build variant label from variant data
  String _buildVariantLabel(Map<String, dynamic> variant) {
    final parts = <String>[];

    if (variant['colorName'] is String && variant['colorName'].isNotEmpty) {
      parts.add(variant['colorName'] as String);
    }

    if (variant['sizeName'] is String && variant['sizeName'].isNotEmpty) {
      parts.add(variant['sizeName'] as String);
    }

    return parts.join(' • ');
  }
}
