import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/chat/data/models/chat_message.dart';
import 'package:zemen/shared/widgets/price_display.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';

class ProductMessageCard extends StatelessWidget {
  final ProductSnapshot product;
  final VoidCallback? onTap;

  const ProductMessageCard({super.key, required this.product, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 260,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppDesignSystem.outlineVariant.withValues(alpha: 0.5),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product Image
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: CachedNetworkImage(
                    imageUrl: normalizeImageUrlForDisplay(
                      product.imageUrl ?? '',
                    ),
                    width: 70,
                    height: 70,
                    fit: BoxFit.contain,
                    color: AppDesignSystem.surfaceContainer,
                    colorBlendMode: BlendMode.dstOver,
                    placeholder:
                        (context, url) =>
                            Container(color: AppDesignSystem.surfaceContainer),
                    errorWidget:
                        (context, url, error) => Container(
                          color: AppDesignSystem.surfaceContainer,
                          child: const Icon(
                            Icons.inventory_2_outlined,
                            size: 24,
                          ),
                        ),
                  ),
                ),
                const SizedBox(width: 12),
                // Product Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppDesignSystem.bodyMedium.copyWith(
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      PriceDisplay(
                        product.price,
                        sourceCurrency: product.currency,
                        style: AppDesignSystem.bodyLarge.copyWith(
                          color: AppDesignSystem.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (product.originalPrice != null &&
                          product.originalPrice! > product.price) ...[
                        const SizedBox(height: 2),
                        PriceDisplay(
                          product.originalPrice!,
                          sourceCurrency: product.currency,
                          style: AppDesignSystem.bodySmall.copyWith(
                            decoration: TextDecoration.lineThrough,
                            color: AppDesignSystem.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (product.category != null && product.category!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                product.category!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppDesignSystem.labelSmall.copyWith(
                  color: AppDesignSystem.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppDesignSystem.outlineVariant),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'View Product',
                  style: AppDesignSystem.labelLarge.copyWith(
                    color: AppDesignSystem.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right,
                  size: 16,
                  color: AppDesignSystem.primary,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
