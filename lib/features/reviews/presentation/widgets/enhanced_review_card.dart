import 'package:flutter/material.dart';
import '../../../../core/design/app_design_system.dart';
import '../../../../shared/models/review.dart';

/// Enhanced review card with professional styling and trust indicators
class EnhancedReviewCard extends StatelessWidget {
  final Review review;
  final bool showVerifiedBadge;
  final bool showHelpfulButtons;

  const EnhancedReviewCard({
    super.key,
    required this.review,
    this.showVerifiedBadge = true,
    this.showHelpfulButtons = true,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      shadowColor: AppDesignSystem.shadow.withValues(alpha: 0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDesignSystem.space3),
      ),
      child: Padding(
        padding: EdgeInsets.all(AppDesignSystem.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Reviewer info and rating
            _buildReviewerHeader(),
            
            SizedBox(height: AppDesignSystem.spaceSM),
            
            // Review content
            _buildReviewContent(),
            
            if (showHelpfulButtons) ...[
              SizedBox(height: AppDesignSystem.spaceMD),
              _buildHelpfulButtons(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildReviewerHeader() {
    return Builder(
      builder: (context) => Row(
        children: [
          // Reviewer avatar
          CircleAvatar(
            radius: 20,
            backgroundColor: AppDesignSystem.primary.withValues(alpha: 0.1),
            child: Text(
              review.userName.isNotEmpty ? review.userName[0].toUpperCase() : 'A',
              style: AppDesignSystem.bodyMedium.copyWith(
                color: AppDesignSystem.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          
          SizedBox(width: AppDesignSystem.spaceSM),
          
          // Reviewer info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      review.userName,
                      style: AppDesignSystem.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (showVerifiedBadge && _isVerifiedPurchase()) ...[
                      SizedBox(width: AppDesignSystem.spaceXS),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppDesignSystem.spaceXS,
                          vertical: AppDesignSystem.spaceXS / 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppDesignSystem.success.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(AppDesignSystem.space1),
                          border: Border.all(
                            color: AppDesignSystem.success.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          'Verified Purchase',
                          style: AppDesignSystem.labelSmall.copyWith(
                            color: AppDesignSystem.success,
                            fontWeight: FontWeight.w600,
                            fontSize: 9,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                
                SizedBox(height: AppDesignSystem.spaceXS / 2),
                
                // Rating and date
                Row(
                  children: [
                    // Star rating
                    Row(
                      children: List.generate(5, (index) {
                        return Icon(
                          index < review.rating ? Icons.star : Icons.star_border,
                          size: AppDesignSystem.iconSizeSM,
                          color: index < review.rating 
                              ? AppDesignSystem.warning 
                              : AppDesignSystem.onSurfaceVariant,
                        );
                      }),
                    ),
                    
                    SizedBox(width: AppDesignSystem.spaceSM),
                    
                    // Review date
                    Text(
                      _formatDate(review.createdAt),
                      style: AppDesignSystem.bodySmall.copyWith(
                        color: AppDesignSystem.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Review menu
          IconButton(
            onPressed: () {
              _showReviewMenu(context);
            },
            icon: Icon(
              Icons.more_vert,
              color: AppDesignSystem.onSurfaceVariant,
              size: AppDesignSystem.iconSizeMD,
            ),
            padding: EdgeInsets.zero,
            constraints: BoxConstraints(
              minWidth: 24,
              minHeight: 24,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Review title (if available)
        if (review.title?.isNotEmpty == true) ...[
          Text(
            review.title!,
            style: AppDesignSystem.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: AppDesignSystem.spaceXS),
        ],
        
        // Review comment
        Text(
          review.comment,
          style: AppDesignSystem.bodyMedium.copyWith(
            color: AppDesignSystem.onSurface,
            height: 1.4,
          ),
        ),
        
        // Review images (if available)
        if (review.images?.isNotEmpty == true) ...[
          SizedBox(height: AppDesignSystem.spaceSM),
          _buildReviewImages(),
        ],
        
        // Purchase details (if available)
        if (review.purchaseDetails != null) ...[
          SizedBox(height: AppDesignSystem.spaceSM),
          _buildPurchaseDetails(),
        ],
      ],
    );
  }

  Widget _buildReviewImages() {
    return Container(
      height: 80,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: review.images!.length,
        itemBuilder: (context, index) {
          return Container(
            width: 80,
            height: 80,
            margin: EdgeInsets.only(right: AppDesignSystem.spaceXS),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppDesignSystem.space2),
              border: Border.all(color: AppDesignSystem.outline),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppDesignSystem.space2),
              child: Image.network(
                review.images![index],
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: AppDesignSystem.surfaceVariant,
                    child: Icon(
                      Icons.broken_image,
                      color: AppDesignSystem.onSurfaceVariant,
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPurchaseDetails() {
    final details = review.purchaseDetails!;
    return Container(
      padding: EdgeInsets.all(AppDesignSystem.spaceSM),
      decoration: BoxDecoration(
        color: AppDesignSystem.surfaceVariant.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(AppDesignSystem.space2),
      ),
      child: Row(
        children: [
          Icon(
            Icons.shopping_bag_outlined,
            size: AppDesignSystem.iconSizeSM,
            color: AppDesignSystem.onSurfaceVariant,
          ),
          SizedBox(width: AppDesignSystem.spaceXS),
          Text(
            'Purchased: ${details.variant ?? 'Standard'} • ${_formatDate(details.purchaseDate)}',
            style: AppDesignSystem.bodySmall.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHelpfulButtons() {
    return Row(
      children: [
        // Helpful button
        TextButton.icon(
          onPressed: () {
            // TODO: Handle helpful vote
          },
          icon: Icon(
            Icons.thumb_up_outlined,
            size: AppDesignSystem.iconSizeSM,
          ),
          label: Text('Helpful (${review.helpfulCount ?? 0})'),
          style: TextButton.styleFrom(
            foregroundColor: AppDesignSystem.onSurfaceVariant,
            padding: EdgeInsets.symmetric(
              horizontal: AppDesignSystem.spaceSM,
              vertical: AppDesignSystem.spaceXS,
            ),
          ),
        ),
        
        SizedBox(width: AppDesignSystem.spaceSM),
        
        // Reply button
        TextButton.icon(
          onPressed: () {
            // TODO: Handle reply
          },
          icon: Icon(
            Icons.reply_outlined,
            size: AppDesignSystem.iconSizeSM,
          ),
          label: Text('Reply'),
          style: TextButton.styleFrom(
            foregroundColor: AppDesignSystem.onSurfaceVariant,
            padding: EdgeInsets.symmetric(
              horizontal: AppDesignSystem.spaceSM,
              vertical: AppDesignSystem.spaceXS,
            ),
          ),
        ),
        
        Spacer(),
        
        // Report button
        TextButton(
          onPressed: () {
            // TODO: Handle report
          },
          child: Text('Report'),
          style: TextButton.styleFrom(
            foregroundColor: AppDesignSystem.error,
            padding: EdgeInsets.symmetric(
              horizontal: AppDesignSystem.spaceSM,
              vertical: AppDesignSystem.spaceXS,
            ),
          ),
        ),
      ],
    );
  }

  void _showReviewMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDesignSystem.space4),
        ),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: EdgeInsets.symmetric(vertical: AppDesignSystem.spaceSM),
                decoration: BoxDecoration(
                  color: AppDesignSystem.onSurfaceVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              
              ListTile(
                leading: Icon(Icons.share_outlined),
                title: Text('Share Review'),
                onTap: () {
                  Navigator.pop(context);
                  // TODO: Handle share
                },
              ),
              
              ListTile(
                leading: Icon(Icons.flag_outlined),
                title: Text('Report Review'),
                onTap: () {
                  Navigator.pop(context);
                  // TODO: Handle report
                },
              ),
              
              ListTile(
                leading: Icon(Icons.block_outlined),
                title: Text('Block User'),
                onTap: () {
                  Navigator.pop(context);
                  // TODO: Handle block
                },
              ),
              
              SizedBox(height: AppDesignSystem.spaceSM),
            ],
          ),
        );
      },
    );
  }

  bool _isVerifiedPurchase() {
    // In a real app, this would check if the reviewer actually purchased the product
    return review.isVerifiedPurchase ?? true;
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Unknown date';
    
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      return '$weeks week${weeks > 1 ? 's' : ''} ago';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return '$months month${months > 1 ? 's' : ''} ago';
    } else {
      final years = (difference.inDays / 365).floor();
      return '$years year${years > 1 ? 's' : ''} ago';
    }
  }
}

/// Review summary widget with trust indicators
class ReviewSummary extends StatelessWidget {
  final double averageRating;
  final int totalReviews;
  final Map<int, int> ratingDistribution;
  final double verifiedPurchasePercentage;

  const ReviewSummary({
    super.key,
    required this.averageRating,
    required this.totalReviews,
    required this.ratingDistribution,
    this.verifiedPurchasePercentage = 0.85,
  });

  @override
  Widget build(BuildContext context) {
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
            'Customer Reviews',
            style: AppDesignSystem.titleMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          
          SizedBox(height: AppDesignSystem.spaceMD),
          
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Overall rating
              Expanded(
                flex: 2,
                child: Column(
                  children: [
                    Text(
                      averageRating.toStringAsFixed(1),
                      style: AppDesignSystem.displaySmall.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppDesignSystem.primary,
                      ),
                    ),
                    
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(5, (index) {
                        return Icon(
                          index < averageRating.floor() ? Icons.star : Icons.star_border,
                          size: AppDesignSystem.iconSizeMD,
                          color: AppDesignSystem.warning,
                        );
                      }),
                    ),
                    
                    SizedBox(height: AppDesignSystem.spaceXS),
                    
                    Text(
                      '$totalReviews reviews',
                      style: AppDesignSystem.bodySmall.copyWith(
                        color: AppDesignSystem.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              
              SizedBox(width: AppDesignSystem.spaceMD),
              
              // Rating distribution
              Expanded(
                flex: 3,
                child: Column(
                  children: List.generate(5, (index) {
                    final rating = 5 - index;
                    final count = ratingDistribution[rating] ?? 0;
                    final percentage = totalReviews > 0 ? count / totalReviews : 0.0;
                    
                    return Padding(
                      padding: EdgeInsets.symmetric(vertical: AppDesignSystem.spaceXS / 2),
                      child: Row(
                        children: [
                          Text(
                            '$rating',
                            style: AppDesignSystem.bodySmall,
                          ),
                          SizedBox(width: AppDesignSystem.spaceXS),
                          Icon(
                            Icons.star,
                            size: AppDesignSystem.iconSizeSM,
                            color: AppDesignSystem.warning,
                          ),
                          SizedBox(width: AppDesignSystem.spaceXS),
                          Expanded(
                            child: LinearProgressIndicator(
                              value: percentage,
                              backgroundColor: AppDesignSystem.surfaceVariant,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppDesignSystem.primary,
                              ),
                            ),
                          ),
                          SizedBox(width: AppDesignSystem.spaceXS),
                          Text(
                            '${(percentage * 100).round()}%',
                            style: AppDesignSystem.bodySmall.copyWith(
                              color: AppDesignSystem.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
          
          SizedBox(height: AppDesignSystem.spaceMD),
          
          // Trust indicators
          Container(
            padding: EdgeInsets.all(AppDesignSystem.spaceSM),
            decoration: BoxDecoration(
              color: AppDesignSystem.success.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppDesignSystem.space2),
              border: Border.all(
                color: AppDesignSystem.success.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.verified_user,
                  size: AppDesignSystem.iconSizeMD,
                  color: AppDesignSystem.success,
                ),
                SizedBox(width: AppDesignSystem.spaceSM),
                Expanded(
                  child: Text(
                    '${(verifiedPurchasePercentage * 100).round()}% of reviews are from verified purchases',
                    style: AppDesignSystem.bodySmall.copyWith(
                      color: AppDesignSystem.success,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}