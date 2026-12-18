import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/products/presentation/providers/product_provider.dart';
import 'package:zemen/shared/widgets/product_section.dart';

/// Displays products with a currently listed discount.
/// This section deliberately avoids countdowns or expiry claims because the
/// product model does not provide a verified promotion end time.
class FlashSalesSection extends ConsumerWidget {
  const FlashSalesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productState = ref.watch(productProvider);
    final discountedProducts = productState.products
        .where((product) => (product.discount ?? 0) >= 50)
        .take(6)
        .toList();

    if (discountedProducts.isEmpty) return const SizedBox.shrink();

    final horizontalMargin = AppDesignSystem.getResponsiveValue(
      context,
      mobile: AppDesignSystem.spaceLG,
      tablet: AppDesignSystem.spaceXL,
      desktop: AppDesignSystem.space2XL,
    );

    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: horizontalMargin,
        vertical: AppDesignSystem.spaceMD,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppDesignSystem.spaceXS),
                decoration: BoxDecoration(
                  color: AppDesignSystem.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
                ),
                child: Icon(
                  Icons.local_offer_outlined,
                  size: 16,
                  color: AppDesignSystem.primary,
                ),
              ),
              const SizedBox(width: AppDesignSystem.spaceSM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SELECTED DISCOUNTS',
                      style: AppDesignSystem.labelLarge.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppDesignSystem.primary,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: AppDesignSystem.spaceXS),
                    Text(
                      'Explore products currently listed with 50% or greater discounts.',
                      style: AppDesignSystem.bodySmall.copyWith(
                        color: AppDesignSystem.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDesignSystem.spaceMD),
          ProductSection(
            products: discountedProducts,
            isLoading: false,
            heroTagPrefix: 'flash_sales',
            maxItems: discountedProducts.length,
          ),
        ],
      ),
    );
  }
}
