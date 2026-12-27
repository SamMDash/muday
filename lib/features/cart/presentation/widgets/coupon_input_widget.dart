import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/design/muday_brand_tokens.dart';
import '../../utils/coupon_redemption_policy.dart';

/// Explains the current coupon limitation without implying a discount is active.
class CouponInputWidget extends StatelessWidget {
  const CouponInputWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: (Theme.of(context).brightness == Brightness.dark
                  ? MudayBrandTokens.champagne
                  : MudayBrandTokens.antiqueGold)
              .withValues(
                alpha: Theme.of(context).brightness == Brightness.dark ? 0.13 : 0.12,
              ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.local_offer_outlined,
              color: AppDesignSystem.warmGold,
              size: 21,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PROMOTIONAL OFFERS',
                    style: AppDesignSystem.labelMedium.copyWith(
                      color: AppDesignSystem.heading,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    CouponRedemptionPolicy.unavailableMessage,
                    style: AppDesignSystem.bodySmall.copyWith(
                      color: AppDesignSystem.onSurfaceSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
