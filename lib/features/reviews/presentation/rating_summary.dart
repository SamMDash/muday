import 'package:flutter/material.dart';

/// Widget for displaying a summary of product ratings
class RatingSummary extends StatelessWidget {
  /// Overall average rating
  final double averageRating;

  /// Total number of reviews
  final int reviewCount;

  /// Distribution of ratings (map keys should be '1' to '5' as strings)
  final Map<String, int> ratingCounts;

  /// Maximum height of the rating bars
  final double barHeight;

  /// Color of the filled rating bars
  final Color? barColor;

  /// Constructor
  const RatingSummary({
    super.key,
    required this.averageRating,
    required this.reviewCount,
    required this.ratingCounts,
    this.barHeight = 10.0,
    this.barColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final actualBarColor = barColor ?? theme.colorScheme.primary;

    // Find the highest count for scaling
    final maxCount =
        ratingCounts.values.isEmpty
            ? 1
            : ratingCounts.values.reduce(
              (max, value) => max > value ? max : value,
            );

    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha((0.05 * 255).toInt()),
            blurRadius: 8.0,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with overall rating and count
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Left side - big number
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    averageRating.toStringAsFixed(1),
                    style: theme.textTheme.headlineLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  Row(
                    children: [
                      for (int i = 1; i <= 5; i++)
                        Icon(
                          i <= averageRating ? Icons.star : Icons.star_border,
                          color:
                              i <= averageRating
                                  ? Colors.amber
                                  : theme.colorScheme.onSurface.withAlpha(
                                    (0.3 * 255).toInt(),
                                  ),
                          size: 16.0,
                        ),
                    ],
                  ),
                ],
              ),

              const SizedBox(width: 16.0),

              // Right side - review count
              Text(
                '$reviewCount ${reviewCount == 1 ? 'review' : 'reviews'}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withAlpha(
                    (0.7 * 255).toInt(),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20.0),

          // Rating distribution bars
          Column(
            children: [
              // Map through each rating from 5 to 1
              for (int rating = 5; rating >= 1; rating--)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    children: [
                      // Rating label
                      SizedBox(
                        width: 24.0,
                        child: Text(
                          '$rating',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),

                      const SizedBox(width: 8.0),

                      // Progress bar
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            // Calculate width based on ratio to maximum
                            final count = ratingCounts['$rating'] ?? 0;
                            final ratio = maxCount > 0 ? count / maxCount : 0.0;
                            final width = ratio * constraints.maxWidth;

                            return Stack(
                              children: [
                                // Background bar
                                Container(
                                  height: barHeight,
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.onSurface
                                        .withAlpha((0.1 * 255).toInt()),
                                    borderRadius: BorderRadius.circular(
                                      barHeight / 2,
                                    ),
                                  ),
                                ),
                                // Filled bar
                                Container(
                                  height: barHeight,
                                  width: width,
                                  decoration: BoxDecoration(
                                    color: actualBarColor,
                                    borderRadius: BorderRadius.circular(
                                      barHeight / 2,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),

                      const SizedBox(width: 8.0),

                      // Count label
                      SizedBox(
                        width: 40.0,
                        child: Text(
                          '${ratingCounts['$rating'] ?? 0}',
                          textAlign: TextAlign.end,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface.withAlpha(
                              (0.7 * 255).toInt(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
