import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:zemen/features/products/data/models/review.dart';
import 'package:zemen/features/products/services/review_service.dart';

/// A widget to display an individual product review
class ReviewCard extends StatefulWidget {
  /// The review to display
  final Review review;
  
  /// Whether the current user can edit this review (if they are the author)
  final bool canEdit;
  
  /// Whether the user is authenticated
  final bool isAuthenticated;
  
  /// Authentication token for the current user
  final String? authToken;
  
  /// Callback when the review is edited
  final Function(Review)? onReviewEdited;
  
  /// Callback when the review is deleted
  final VoidCallback? onReviewDeleted;

  /// Constructor
  const ReviewCard({
    super.key,
    required this.review,
    this.canEdit = false,
    this.isAuthenticated = false,
    this.authToken,
    this.onReviewEdited,
    this.onReviewDeleted,
  });

  @override
  State<ReviewCard> createState() => _ReviewCardState();
}

class _ReviewCardState extends State<ReviewCard> {
  late Review _review;
  bool _isLoading = false;
  late Future<ReviewService> _reviewServiceFuture;
  
  @override
  void initState() {
    super.initState();
    _review = widget.review;
    _reviewServiceFuture = ReviewService.create();
  }
  
  @override
  void didUpdateWidget(ReviewCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.review != widget.review) {
      _review = widget.review;
    }
  }
  
  /// Format date to a readable string
  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    
    // If less than 24 hours, show relative time
    if (difference.inHours < 24) {
      if (difference.inMinutes < 1) {
        return 'Just now';
      } else if (difference.inHours < 1) {
        return '${difference.inMinutes}m ago';
      } else {
        return '${difference.inHours}h ago';
      }
    } else if (difference.inDays < 7) { 
      // If less than a week, show days ago
      return '${difference.inDays}d ago';
    } else {
      // Otherwise show date
      return DateFormat('MMM d, y').format(date);
    }
  }
  
  /// Toggle the helpful status of this review
  Future<void> _toggleHelpful() async {
    if (!widget.isAuthenticated || widget.authToken == null) {
      // Show sign-in prompt
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in to mark reviews as helpful'),
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }
    
    setState(() {
      _isLoading = true;
    });
    
    try {
      final reviewService = await _reviewServiceFuture;
      await reviewService.markReviewHelpful(
        _review.id,
        !_review.isHelpful,
        widget.authToken!,
      );
      
      if (!mounted) return;
      
      setState(() {
        _review = _review.copyWith(
          isHelpful: !_review.isHelpful,
          helpfulCount: _review.isHelpful 
              ? _review.helpfulCount - 1 
              : _review.helpfulCount + 1,
        );
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      
      setState(() {
        _isLoading = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to mark review as helpful: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
  
  /// Delete this review
  Future<void> _deleteReview() async {
    if (!widget.canEdit || widget.authToken == null) return;
    
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Review'),
        content: const Text(
          'Are you sure you want to delete this review? This action cannot be undone.'
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );
    
    if (confirmed != true) return;
    
    setState(() {
      _isLoading = true;
    });
    
    try {
      final reviewService = await _reviewServiceFuture;
      await reviewService.deleteReview(_review.id, widget.authToken!);
      
      if (!mounted) return;
      
      // Notify parent that review was deleted
      if (widget.onReviewDeleted != null) {
        widget.onReviewDeleted!();
      }
    } catch (e) {
      if (!mounted) return;
      
      setState(() {
        _isLoading = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete review: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPending = _review.id.startsWith('pending_');
    
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      elevation: 1.0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Review header with user info, rating and date
            Row(
              children: [
                // User avatar
                CircleAvatar(
                  backgroundImage: _review.userImage != null 
                      ? NetworkImage(_review.userImage!) 
                      : null,
                  onBackgroundImageError: (_, __) => {},
                  child: _review.userImage == null 
                      ? Text(_review.userName.isNotEmpty 
                          ? _review.userName[0].toUpperCase() 
                          : '?') 
                      : Icon(Icons.error, color: Colors.red),
                ),
                const SizedBox(width: 12.0),
                // User name and verification
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _review.userName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (isPending)
                        Text(
                          'Pending upload',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                    ],
                  ),
                ),
                // Date
                Text(
                  _formatDate(_review.updatedAt),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withAlpha((0.6 * 255).toInt()),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 12.0),
            
            // Rating stars
            Row(
              children: [
                for (int i = 1; i <= 5; i++)
                  Icon(
                    i <= _review.rating ? Icons.star : Icons.star_border,
                    color: i <= _review.rating 
                        ? Colors.amber 
                        : theme.colorScheme.onSurface.withAlpha((0.3 * 255).toInt()),
                    size: 18.0,
                  ),
                const SizedBox(width: 8.0),
                Text(
                  _review.rating.toString(),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 12.0),
            
            // Review title
            Text(
              _review.title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            
            const SizedBox(height: 8.0),
            
            // Review content
            Text(
              _review.comment,
              style: theme.textTheme.bodyMedium,
            ),
            
            const SizedBox(height: 16.0),
            
            // Actions row
            Row(
              children: [
                // Helpful button
                if (!widget.canEdit)
                  TextButton.icon(
                    onPressed: _isLoading ? null : _toggleHelpful,
                    icon: Icon(
                      _review.isHelpful ? Icons.thumb_up : Icons.thumb_up_outlined,
                      size: 16.0,
                      color: _review.isHelpful 
                          ? theme.colorScheme.primary 
                          : theme.colorScheme.onSurface.withAlpha((0.6 * 255).toInt()),
                    ),
                    label: Text(
                      'Helpful (${_review.helpfulCount})',
                      style: TextStyle(
                        color: _review.isHelpful 
                            ? theme.colorScheme.primary 
                            : theme.colorScheme.onSurface.withAlpha((0.6 * 255).toInt()),
                      ),
                    ),
                  ),
                
                const Spacer(),
                
                // Edit/delete buttons for owner
                if (widget.canEdit) ...[
                  TextButton.icon(
                    onPressed: () {
                      if (widget.onReviewEdited != null) {
                        // Navigation to edit page would happen in the parent widget
                        widget.onReviewEdited!(_review);
                      }
                    },
                    icon: const Icon(Icons.edit_outlined, size: 16.0),
                    label: const Text('Edit'),
                  ),
                  const SizedBox(width: 8.0),
                  TextButton.icon(
                    onPressed: _isLoading ? null : _deleteReview,
                    icon: const Icon(Icons.delete_outline, size: 16.0),
                    label: Text(
                      'Delete',
                      style: TextStyle(
                        color: theme.colorScheme.error,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}