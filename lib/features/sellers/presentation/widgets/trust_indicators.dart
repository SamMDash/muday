import 'package:flutter/material.dart';
import '../../../../core/design/app_design_system.dart';

class SellerVerificationBadge extends StatelessWidget {
  const SellerVerificationBadge({super.key, this.compact = false});

  final bool compact;

  static const Color _verifiedBlue = Color(0xFF1DA1F2);

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = compact ? 8.0 : 12.0;
    final verticalPadding = compact ? 4.0 : 6.0;
    final iconSize = compact ? 12.0 : 14.0;
    final textStyle = compact
        ? AppDesignSystem.labelSmall.copyWith(
            color: _verifiedBlue,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          )
        : AppDesignSystem.labelMedium.copyWith(
            color: _verifiedBlue,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
          );

    return Container(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: verticalPadding),
      decoration: BoxDecoration(
        color: _verifiedBlue.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _verifiedBlue.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.verified, size: iconSize, color: _verifiedBlue),
          SizedBox(width: compact ? 4 : 6),
          Text('Verified Seller', style: textStyle),
        ],
      ),
    );
  }
}

/// Product trust indicators specifically for products
class ProductTrustIndicators extends StatelessWidget {
  final bool isAuthentic;
  final bool hasWarranty;
  final bool isFastDelivery;
  final double rating;
  final int reviewCount;
  final bool isNewArrival;
  final bool isBestseller;

  const ProductTrustIndicators({
    super.key,
    this.isAuthentic = true,
    this.hasWarranty = false,
    this.isFastDelivery = false,
    required this.rating,
    required this.reviewCount,
    this.isNewArrival = false,
    this.isBestseller = false,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppDesignSystem.spaceXS,
      runSpacing: AppDesignSystem.spaceXS,
      children: [
        if (isAuthentic)
          _buildProductBadge(
            'Authentic',
            Icons.verified_user,
            AppDesignSystem.success,
          ),
        if (hasWarranty)
          _buildProductBadge('Warranty', Icons.security, AppDesignSystem.info),
        if (isFastDelivery)
          _buildProductBadge(
            'Fast Delivery',
            Icons.speed,
            AppDesignSystem.warning,
          ),
        if (rating >= 4.0)
          _buildProductBadge(
            '${rating.toStringAsFixed(1)}★ ($reviewCount)',
            Icons.star,
            AppDesignSystem.warning,
          ),
        if (isNewArrival)
          _buildProductBadge('New', Icons.fiber_new, AppDesignSystem.info),
        if (isBestseller)
          _buildProductBadge(
            'Bestseller',
            Icons.trending_up,
            AppDesignSystem.success,
          ),
      ],
    );
  }

  Widget _buildProductBadge(String text, IconData icon, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppDesignSystem.spaceXS,
        vertical: AppDesignSystem.spaceXS / 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppDesignSystem.space1),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppDesignSystem.iconSizeSM, color: color),
          SizedBox(width: AppDesignSystem.spaceXS / 2),
          Text(
            text,
            style: AppDesignSystem.labelSmall.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}
