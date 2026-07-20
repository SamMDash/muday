import 'package:flutter/material.dart';
import '../../../../core/design/app_design_system.dart';

class SellerVerificationBadge extends StatelessWidget {
  const SellerVerificationBadge({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = compact ? 8.0 : 12.0;
    final verticalPadding = compact ? 4.0 : 6.0;
    final iconSize = compact ? 12.0 : 14.0;
    final textStyle = compact
        ? AppDesignSystem.labelSmall.copyWith(
            color: AppDesignSystem.success,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          )
        : AppDesignSystem.labelMedium.copyWith(
            color: AppDesignSystem.success,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
          );

    return Container(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: verticalPadding),
      decoration: BoxDecoration(
        color: AppDesignSystem.success.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppDesignSystem.success.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, size: iconSize, color: AppDesignSystem.success),
          SizedBox(width: compact ? 4 : 6),
          Text('Verified Seller', style: textStyle),
        ],
      ),
    );
  }
}

/// Professional trust indicators for sellers and products
class TrustIndicators extends StatelessWidget {
  final bool isVerified;
  final double rating;
  final int reviewCount;
  final int completedOrders;
  final String? verificationBadge;
  final bool hasReturnPolicy;
  final bool hasSecurePayment;
  final String? businessLicense;
  final int yearsInBusiness;
  final bool showDetailed;

  const TrustIndicators({
    super.key,
    required this.isVerified,
    required this.rating,
    required this.reviewCount,
    required this.completedOrders,
    this.verificationBadge,
    this.hasReturnPolicy = false,
    this.hasSecurePayment = true,
    this.businessLicense,
    this.yearsInBusiness = 0,
    this.showDetailed = false,
  });

  @override
  Widget build(BuildContext context) {
    if (showDetailed) {
      return _buildDetailedTrustIndicators();
    } else {
      return _buildCompactTrustIndicators();
    }
  }

  Widget _buildCompactTrustIndicators() {
    return Wrap(
      spacing: AppDesignSystem.spaceSM,
      runSpacing: AppDesignSystem.spaceXS,
      children: [
        if (isVerified)
          const SellerVerificationBadge(compact: true),
        if (rating >= 4.0)
          _buildTrustBadge(
            '${rating.toStringAsFixed(1)}★',
            Icons.star,
            AppDesignSystem.warning,
          ),
        if (completedOrders >= 100)
          _buildTrustBadge(
            '${_formatNumber(completedOrders)} orders',
            Icons.shopping_bag,
            AppDesignSystem.info,
          ),
        if (hasReturnPolicy)
          _buildTrustBadge(
            'Returns',
            Icons.assignment_return,
            AppDesignSystem.primary,
          ),
        if (hasSecurePayment)
          _buildTrustBadge('Secure', Icons.security, AppDesignSystem.success),
      ],
    );
  }

  Widget _buildDetailedTrustIndicators() {
    return Container(
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(AppDesignSystem.space3),
        border: Border.all(color: AppDesignSystem.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Trust & Safety',
            style: AppDesignSystem.titleMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: AppDesignSystem.spaceMD),

          // Verification status
          _buildDetailedTrustItem(
            icon: isVerified ? Icons.verified : Icons.cancel,
            title: 'Business Verification',
            value: isVerified ? 'Verified' : 'Not Verified',
            color: isVerified ? AppDesignSystem.success : AppDesignSystem.error,
            subtitle:
                isVerified
                    ? 'Identity and business documents confirmed'
                    : 'Verification pending',
          ),

          SizedBox(height: AppDesignSystem.spaceMD),

          // Rating and reviews
          _buildDetailedTrustItem(
            icon: Icons.star_rate,
            title: 'Customer Rating',
            value: '${rating.toStringAsFixed(1)}/5.0',
            color: _getRatingColor(rating),
            subtitle: '$reviewCount customer reviews',
          ),

          SizedBox(height: AppDesignSystem.spaceMD),

          // Order history
          _buildDetailedTrustItem(
            icon: Icons.history,
            title: 'Order History',
            value: '${_formatNumber(completedOrders)} completed',
            color: AppDesignSystem.info,
            subtitle:
                yearsInBusiness > 0
                    ? '$yearsInBusiness years in business'
                    : 'New seller',
          ),

          SizedBox(height: AppDesignSystem.spaceMD),

          // Policies
          Row(
            children: [
              Expanded(
                child: _buildPolicyBadge(
                  'Return Policy',
                  hasReturnPolicy,
                  Icons.assignment_return,
                ),
              ),
              SizedBox(width: AppDesignSystem.spaceSM),
              Expanded(
                child: _buildPolicyBadge(
                  'Secure Payment',
                  hasSecurePayment,
                  Icons.security,
                ),
              ),
            ],
          ),

          if (businessLicense != null) ...[
            SizedBox(height: AppDesignSystem.spaceMD),
            _buildDetailedTrustItem(
              icon: Icons.business,
              title: 'Business License',
              value: 'Licensed',
              color: AppDesignSystem.success,
              subtitle: 'Valid business registration',
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTrustBadge(String text, IconData icon, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppDesignSystem.spaceSM,
        vertical: AppDesignSystem.spaceXS,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppDesignSystem.space2),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppDesignSystem.iconSizeSM, color: color),
          SizedBox(width: AppDesignSystem.spaceXS),
          Text(
            text,
            style: AppDesignSystem.labelSmall.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailedTrustItem({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppDesignSystem.space2),
          ),
          child: Icon(icon, color: color, size: AppDesignSystem.iconSizeMD),
        ),
        SizedBox(width: AppDesignSystem.spaceMD),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: AppDesignSystem.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    value,
                    style: AppDesignSystem.bodyMedium.copyWith(
                      color: color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppDesignSystem.spaceXS),
              Text(
                subtitle,
                style: AppDesignSystem.bodySmall.copyWith(
                  color: AppDesignSystem.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPolicyBadge(String title, bool hasPolicy, IconData icon) {
    final color = hasPolicy ? AppDesignSystem.success : AppDesignSystem.outline;

    return Container(
      padding: EdgeInsets.all(AppDesignSystem.spaceSM),
      decoration: BoxDecoration(
        color:
            hasPolicy
                ? color.withValues(alpha: 0.1)
                : AppDesignSystem.surfaceVariant,
        borderRadius: BorderRadius.circular(AppDesignSystem.space2),
        border: Border.all(color: color),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: hasPolicy ? color : AppDesignSystem.onSurfaceVariant,
            size: AppDesignSystem.iconSizeMD,
          ),
          SizedBox(height: AppDesignSystem.spaceXS),
          Text(
            title,
            style: AppDesignSystem.labelSmall.copyWith(
              color: hasPolicy ? color : AppDesignSystem.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppDesignSystem.spaceXS),
          Icon(
            hasPolicy ? Icons.check_circle : Icons.cancel,
            color: hasPolicy ? color : AppDesignSystem.onSurfaceVariant,
            size: AppDesignSystem.iconSizeSM,
          ),
        ],
      ),
    );
  }

  Color _getRatingColor(double rating) {
    if (rating >= 4.5) return AppDesignSystem.success;
    if (rating >= 4.0) return AppDesignSystem.warning;
    if (rating >= 3.0) return Color(0xFFFF9800); // Orange
    return AppDesignSystem.error;
  }

  String _formatNumber(int number) {
    if (number >= 1000000) {
      return '${(number / 1000000).toStringAsFixed(1)}M';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    }
    return number.toString();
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
