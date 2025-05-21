import 'package:flutter/material.dart';

/// A widget that displays a summary of product reviews, including average rating and rating distribution
class ReviewSummary extends StatelessWidget {
  /// Average rating of the product (1-5)
  final double averageRating;
  
  /// Total number of reviews
  final int totalReviews;
  
  /// Distribution of ratings (by star count)
  /// Map keys should be: '5', '4', '3', '2', '1'
  final Map<String, int> ratingCounts;
  
  /// Callback when a filter is selected
  final Function(int)? onRatingFilterSelected;
  
  /// Currently selected rating filter
  final int? selectedRatingFilter;
  
  /// Constructor
  const ReviewSummary({
    super.key,
    required this.averageRating,
    required this.totalReviews,
    required this.ratingCounts,
    this.onRatingFilterSelected,
    this.selectedRatingFilter,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: theme.colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Overall rating section
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Average rating display
                Column(
                  children: [
                    Text(
                      averageRating.toStringAsFixed(1),
                      style: theme.textTheme.headlineLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Row(
                      children: List.generate(
                        5,
                        (index) => Icon(
                          index < averageRating ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                          size: 16,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$totalReviews reviews',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
                
                const SizedBox(width: 24),
                
                // Rating distribution bars
                Expanded(
                  child: Column(
                    children: [
                      for (int i = 5; i >= 1; i--)
                        _buildRatingBar(
                          context,
                          i,
                          ratingCounts[i.toString()] ?? 0,
                          totalReviews,
                          theme,
                        ),
                    ],
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            // Rating filter chips
            if (onRatingFilterSelected != null)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilterChip(
                      label: const Text('All Ratings'),
                      selected: selectedRatingFilter == null,
                      onSelected: (selected) {
                        if (selected) {
                          onRatingFilterSelected!(0); // 0 means no filter
                        }
                      },
                    ),
                    const SizedBox(width: 8),
                    ...List.generate(5, (index) {
                      final rating = 5 - index;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: FilterChip(
                          label: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('$rating'),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.star,
                                size: 16,
                                color: Colors.amber,
                              ),
                            ],
                          ),
                          selected: selectedRatingFilter == rating,
                          onSelected: (selected) {
                            if (selected) {
                              onRatingFilterSelected!(rating);
                            }
                          },
                        ),
                      );
                    }),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
  
  /// Build an individual rating bar for the distribution chart
  Widget _buildRatingBar(
    BuildContext context,
    int rating,
    int count,
    int total,
    ThemeData theme,
  ) {
    // Calculate percentage (avoid division by zero)
    final double percentage = total > 0 ? count / total : 0;
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: InkWell(
        onTap: onRatingFilterSelected != null
            ? () => onRatingFilterSelected!(rating)
            : null,
        child: Row(
          children: [
            Text(
              '$rating',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.star,
              color: Colors.amber,
              size: 16,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Stack(
                children: [
                  // Background bar (empty)
                  Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  // Filled portion of the bar
                  FractionallySizedBox(
                    widthFactor: percentage,
                    child: Container(
                      height: 8,
                      decoration: BoxDecoration(
                        color: Colors.amber.shade700,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 24,
              child: Text(
                '$count',
                textAlign: TextAlign.end,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}