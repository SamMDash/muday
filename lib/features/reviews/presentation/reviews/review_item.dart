import 'package:flutter/material.dart';

class ReviewItem extends StatelessWidget {
  final String reviewerName;
  final double rating;
  final String date;
  final String comment;
  final int helpfulVotes;
  final String? fitType;
  final String? sizePurchased;
  final String? reviewTag;
  final VoidCallback onHelpfulPressed;

  const ReviewItem({
    super.key,
    required this.reviewerName,
    required this.rating,
    required this.date,
    required this.comment,
    this.helpfulVotes = 0,
    this.fitType,
    this.sizePurchased,
    this.reviewTag,
    required this.onHelpfulPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Colors.grey.shade200,
            width: 1,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Star rating and date
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildStarRating(rating),
              Text(
                date,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          
          // Review tags (if any)
          if (reviewTag != null) ...[
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        reviewTag!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          
          // Fit and Size information (if provided)
          if (fitType != null || sizePurchased != null)
            Row(
              children: [
                if (fitType != null)
                  Text(
                    'Fit: $fitType',
                    style: theme.textTheme.bodySmall,
                  ),
                if (fitType != null && sizePurchased != null)
                  const SizedBox(width: 16),
                if (sizePurchased != null)
                  Text(
                    'Size Purchased: $sizePurchased',
                    style: theme.textTheme.bodySmall,
                  ),
              ],
            ),
          const SizedBox(height: 12),
          
          // Comment text
          Text(
            comment,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          
          // Reviewer name and helpful button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '- $reviewerName',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton.icon(
                onPressed: onHelpfulPressed,
                icon: const Icon(Icons.thumb_up_outlined, size: 16),
                label: Text('Helpful ($helpfulVotes)'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 36),
                  foregroundColor: Colors.black87,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildStarRating(double rating) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        if (index < rating.floor()) {
          return const Icon(Icons.star, color: Colors.amber, size: 18);
        } else if (index == rating.floor() && rating % 1 > 0) {
          return const Icon(Icons.star_half, color: Colors.amber, size: 18);
        } else {
          return const Icon(Icons.star_outline, color: Colors.amber, size: 18);
        }
      }),
    );
  }
}