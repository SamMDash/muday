import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/shared/widgets/price_display.dart';
import 'package:zemen/core/design/app_design_system.dart';

/// Reusable "Added To Bag" bottom sheet that appears when items are added to cart
/// Shows confirmation with product details and "View Bag" button
class AddedToBagSheet extends ConsumerWidget {
  final String productName;
  final double price;
  final double? originalPrice;
  final String? imageUrl;
  final String? size;
  final String? color;
  final int cartItemCount;
  final VoidCallback? onViewBag;
  final String currency; // Currency code for the product price

  const AddedToBagSheet({
    super.key,
    required this.productName,
    required this.price,
    this.originalPrice,
    this.imageUrl,
    this.size,
    this.color,
    required this.cartItemCount,
    this.onViewBag,
    this.currency = 'ETB', // Default to ETB
  });

  /// Static method to show the bottom sheet
  static void show(
    BuildContext context, {
    required String productName,
    required double price,
    double? originalPrice,
    String? imageUrl,
    String? size,
    String? color,
    required int cartItemCount,
    VoidCallback? onViewBag,
    String currency = 'ETB', // Default to ETB
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppDesignSystem.surface,
      constraints: const BoxConstraints(maxWidth: 540),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return AddedToBagSheet(
          productName: productName,
          price: price,
          originalPrice: originalPrice,
          imageUrl: imageUrl,
          size: size,
          color: color,
          cartItemCount: cartItemCount,
          onViewBag: onViewBag,
          currency: currency,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasDiscount = originalPrice != null && originalPrice! > price;
    final authState = ref.watch(authServiceProvider);

    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header with close button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Success icon and text
              Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: AppDesignSystem.secondary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Added To Bag',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppDesignSystem.onSurface,
                    ),
                  ),
                ],
              ),

              // Close button
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Icon(Icons.close, size: 24, color: AppDesignSystem.onSurface),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Product details
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product image
              Container(
                width: 80,
                height: 100,
                decoration: BoxDecoration(
                  color: AppDesignSystem.surfaceVariant,
                  borderRadius: BorderRadius.circular(8),
                ),
                child:
                    imageUrl != null && imageUrl!.isNotEmpty
                        ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return _buildPlaceholderImage();
                            },
                          ),
                        )
                        : _buildPlaceholderImage(),
              ),

              const SizedBox(width: 16),

              // Product info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Product name
                    Text(
                      productName,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: AppDesignSystem.onSurface,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),

                    const SizedBox(height: 8),

                    // Price
                    Row(
                      children: [
                        PriceDisplay(
                          price,
                          sourceCurrency: currency,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: hasDiscount ? AppDesignSystem.error : AppDesignSystem.heading,
                          ),
                        ),
                        if (hasDiscount) ...[
                          const SizedBox(width: 8),
                          PriceDisplay(
                            originalPrice!,
                            sourceCurrency: currency,
                            style: TextStyle(
                              fontSize: 14,
                              color: AppDesignSystem.onSurfaceSecondary,
                              decoration: TextDecoration.lineThrough,
                              decorationColor: AppDesignSystem.onSurfaceSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),

                    // Discount text (if applicable)
                    if (hasDiscount) ...[
                      const SizedBox(height: 4),
                      const Text(
                        'Up to 80% Off Sitewide! Prices as Marked',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppDesignSystem.error,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],

                    const SizedBox(height: 8),

                    // Size and Color info
                    if (size != null || color != null)
                      Text(
                        [
                          if (size != null) 'Size: $size',
                          if (color != null) 'Color: $color',
                        ].join(' | '),
                        style: AppDesignSystem.bodySmall.copyWith(color: AppDesignSystem.onSurfaceSecondary),
                      ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 32),

          // View Bag button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                onViewBag?.call();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppDesignSystem.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
                elevation: 0,
              ),
              child: Text(
                'View Bag ($cartItemCount)',
                style: TextStyle(
                  color: AppDesignSystem.darkOnPrimary, // Maintain contrast on the gold action button
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Sync message - only show if user is not authenticated
          if (!authState.isAuthenticated) ...[
            const Text(
              'Don\'t lose your bag! Sync it to your email.',
              style: AppDesignSystem.bodySmall.copyWith(color: AppDesignSystem.onSurfaceSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }

  Widget _buildPlaceholderImage() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        color: AppDesignSystem.surfaceVariant,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(Icons.image_outlined, color: AppDesignSystem.onSurfaceSecondary, size: 30),
    );
  }
}
