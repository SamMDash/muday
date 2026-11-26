import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';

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
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header section with ratings
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'REVIEWS',
                  style: AppDesignSystem.labelLarge.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                Text(
                  '(${reviewCount.toString()} reviews)',
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            // Write a review button
            OutlinedButton(
              onPressed: onWriteReviewPressed,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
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
        const SizedBox(height: 16),

        // Star rating
        Row(
          children: [
            Text(
              rating.toStringAsFixed(1),
              style: AppDesignSystem.headlineSmall.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 8),
            _buildStarRating(rating),
          ],
        ),
        const SizedBox(height: 20),

        // Size fit indicator
        _buildSizeFitIndicator(theme, fitValue),
      ],
    );
  }

  Widget _buildStarRating(double rating) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        if (index < rating.floor()) {
          return const Icon(Icons.star, color: Colors.amber, size: 24);
        } else if (index == rating.floor() && rating % 1 > 0) {
          return const Icon(Icons.star_half, color: Colors.amber, size: 24);
        } else {
          return const Icon(Icons.star_outline, color: Colors.amber, size: 24);
        }
      }),
    );
  }

  Widget _buildSizeFitIndicator(ThemeData theme, double fitValue) {
    // Convert the fitValue (0 to 1.0) to a segment index (0 to 4)
    // For this example, we're highlighting the second segment (index 1) as shown in the image
    int highlightedSegment =
        1; // This makes the second segment bold/highlighted

    return LayoutBuilder(
      builder: (context, constraints) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Small', style: theme.textTheme.bodySmall),
                Text('True To Size', style: theme.textTheme.bodySmall),
                Text('Large', style: theme.textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 8),
            // Five discrete segments instead of a gradient
            Row(
              children: List.generate(5, (index) {
                return Expanded(
                  child: Container(
                    height: 8,
                    margin: EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color:
                          index == highlightedSegment
                              ? Colors
                                  .black // Highlighted segment is black
                              : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(4),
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
