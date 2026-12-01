import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';

/// Rating overview for a product: big score, stars, review count and the
/// size-fit meter. Built on the Clean Marketplace tokens so it follows
/// light and dark themes.
class ReviewsSummary extends StatelessWidget {
  final double rating;
  final int reviewCount;
  final double fitValue; // 0 = Small, 0.5 = True to Size, 1 = Large
  final VoidCallback onWriteReviewPressed;

  const ReviewsSummary({
    super.key,
    required this.rating,
    required this.reviewCount,
    this.fitValue = 0.5, // Default is "True to Size"
    required this.onWriteReviewPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  rating.toStringAsFixed(1),
                  style: AppDesignSystem.displaySmall.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppDesignSystem.heading,
                  ),
                ),
                const SizedBox(width: 10),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildStarRating(rating),
                      const SizedBox(height: 4),
                      Text(
                        'Based on $reviewCount review${reviewCount == 1 ? '' : 's'}',
                        style: AppDesignSystem.bodySmall.copyWith(
                          color: AppDesignSystem.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            OutlinedButton(
              onPressed: onWriteReviewPressed,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
                ),
                side: BorderSide(color: AppDesignSystem.border),
                foregroundColor: AppDesignSystem.heading,
              ),
              child: Text(
                'Write a review',
                style: AppDesignSystem.labelLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _buildSizeFitIndicator(fitValue),
      ],
    );
  }

  Widget _buildStarRating(double rating) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        if (index < rating.floor()) {
          return Icon(Icons.star, color: const Color(0xFFF5A623), size: 18);
        } else if (index == rating.floor() && rating % 1 > 0) {
          return Icon(Icons.star_half, color: const Color(0xFFF5A623), size: 18);
        } else {
          return Icon(
            Icons.star_outline,
            color: AppDesignSystem.onSurfaceVariant,
            size: 18,
          );
        }
      }),
    );
  }

  Widget _buildSizeFitIndicator(double fitValue) {
    // Map the 0–1 fit value onto the five segments (0–4).
    final highlightedSegment = (fitValue * 4).round().clamp(0, 4);

    return LayoutBuilder(
      builder: (context, constraints) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Small',
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: highlightedSegment <= 1
                        ? AppDesignSystem.heading
                        : AppDesignSystem.onSurfaceVariant,
                    fontWeight: highlightedSegment <= 1
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                ),
                Text(
                  'True to size',
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: highlightedSegment == 2
                        ? AppDesignSystem.heading
                        : AppDesignSystem.onSurfaceVariant,
                    fontWeight: highlightedSegment == 2
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                ),
                Text(
                  'Large',
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: highlightedSegment >= 3
                        ? AppDesignSystem.heading
                        : AppDesignSystem.onSurfaceVariant,
                    fontWeight: highlightedSegment >= 3
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: List.generate(5, (index) {
                return Expanded(
                  child: Container(
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: index == highlightedSegment
                          ? AppDesignSystem.primary
                          : AppDesignSystem.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                );
              }),
            ),
          ],
        );
      },
    );
  }
}
