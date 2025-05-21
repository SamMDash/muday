import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:zemen/features/products/data/models/review.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/products/services/review_service.dart';
import 'package:zemen/features/products/presentation/widgets/reviews/review_summary.dart';

/// A comprehensive widget for displaying and filtering product reviews
class ReviewsSection extends ConsumerStatefulWidget {
  /// The product ID for which to display reviews
  final String productId;

  /// Constructor
  const ReviewsSection({
    super.key,
    required this.productId,
  });

  @override
  ConsumerState<ReviewsSection> createState() => _ReviewsSectionState();
}

class _ReviewsSectionState extends ConsumerState<ReviewsSection> {
  late Future<ReviewService> _reviewServiceFuture;
  // Initialize with empty data to avoid LateInitializationError
  late Future<Map<String, dynamic>> _reviewStatsFuture = Future.value({
    'averageRating': 0.0,
    'totalReviews': 0,
    'ratingCounts': {'5': 0, '4': 0, '3': 0, '2': 0, '1': 0}
  });
  // Initialize with empty list to avoid LateInitializationError
  late Future<List<Review>> _reviewsFuture = Future.value([]);
  
  String _sortBy = 'newest';
  bool _verifiedOnly = false;
  int? _starFilter;
  int _page = 1;
  final int _limit = 5;
  bool _hasMoreReviews = true;
  bool _isLoadingMore = false;
  List<Review> _loadedReviews = [];
  
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _reviewServiceFuture = ReviewService.create();
    _initReviewData();
    
    // Add scroll listener for pagination
    _scrollController.addListener(_scrollListener);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
  
  void _scrollListener() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent * 0.8 &&
        !_isLoadingMore &&
        _hasMoreReviews) {
      _loadMoreReviews();
    }
  }
  
  Future<void> _initReviewData() async {
    final reviewService = await _reviewServiceFuture;
    
    setState(() {
      _reviewStatsFuture = reviewService.getReviewStats(widget.productId);
      _reviewsFuture = _fetchReviews();
    });
  }
  
  Future<List<Review>> _fetchReviews() async {
    final reviewService = await _reviewServiceFuture;
    
    final reviews = await reviewService.getProductReviewsSorted(
      widget.productId,
      sortBy: _sortBy,
      verifiedOnly: _verifiedOnly,
      starFilter: _starFilter,
      page: _page,
      limit: _limit,
    );
    
    // Check if we received fewer reviews than requested, indicating we've reached the end
    if (reviews.length < _limit) {
      _hasMoreReviews = false;
    }
    
    return reviews;
  }
  
  Future<void> _loadMoreReviews() async {
    if (!_hasMoreReviews || _isLoadingMore) return;
    
    setState(() {
      _isLoadingMore = true;
    });
    
    try {
      _page++;
      final newReviews = await _fetchReviews();
      
      setState(() {
        _loadedReviews.addAll(newReviews);
        _isLoadingMore = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingMore = false;
      });
    }
  }
  
  Future<void> _applyFilters({String? sortBy, bool? verifiedOnly, int? starFilter}) async {
    setState(() {
      if (sortBy != null) _sortBy = sortBy;
      if (verifiedOnly != null) _verifiedOnly = verifiedOnly;
      if (starFilter != null && starFilter > 0) {
        _starFilter = starFilter;
      } else {
        _starFilter = null;
      }
      _page = 1;
      _hasMoreReviews = true;
      _loadedReviews = [];
      _reviewsFuture = _fetchReviews();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = ref.watch(authServiceProvider);
    final isLoggedIn = authState.isAuthenticated;
    final userId = authState.user?.id;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title with review count
        FutureBuilder<Map<String, dynamic>>(
          future: _reviewStatsFuture,
          builder: (context, snapshot) {
            int reviewCount = 0;
            if (snapshot.hasData) {
              reviewCount = snapshot.data!['totalReviews'] ?? 0;
            }
            
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Customer Reviews ($reviewCount)',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    // Open filter/sort options dialog
                    _showFilterDialog(context);
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.filter_list, size: 16),
                      const SizedBox(width: 4),
                      Text(_getFilterSortText()),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        
        const SizedBox(height: 16),
        
        // Review statistics summary
        FutureBuilder<Map<String, dynamic>>(
          future: _reviewStatsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            
            if (snapshot.hasError) {
              return const Text('Failed to load review statistics');
            }
            
            if (!snapshot.hasData) {
              return const Text('No reviews available');
            }
            
            final stats = snapshot.data!;
            final double averageRating = (stats['averageRating'] is int)
                ? (stats['averageRating'] as int).toDouble()
                : stats['averageRating'] ?? 0.0;
                
            final int totalReviews = stats['totalReviews'] ?? 0;
            Map<String, int> ratingCounts = {};
            
            if (stats['ratingCounts'] != null) {
              final countsData = stats['ratingCounts'] as Map<String, dynamic>;
              countsData.forEach((key, value) {
                ratingCounts[key] = value is int ? value : 0;
              });
            } else {
              ratingCounts = {
                '5': 0, '4': 0, '3': 0, '2': 0, '1': 0,
              };
            }
            
            return ReviewSummary(
              averageRating: averageRating,
              totalReviews: totalReviews,
              ratingCounts: ratingCounts,
              onRatingFilterSelected: (rating) {
                _applyFilters(starFilter: rating);
              },
              selectedRatingFilter: _starFilter,
            );
          },
        ),
        
        const SizedBox(height: 24),
        
        // Active filters display
        if (_verifiedOnly || _starFilter != null)
          Wrap(
            spacing: 8,
            children: [
              if (_verifiedOnly)
                Chip(
                  label: const Text('Verified Purchases Only'),
                  onDeleted: () {
                    _applyFilters(verifiedOnly: false);
                  },
                ),
              if (_starFilter != null)
                Chip(
                  label: Text('$_starFilter Stars'),
                  onDeleted: () {
                    _applyFilters(starFilter: 0);
                  },
                ),
            ],
          ),
          
        if (_verifiedOnly || _starFilter != null)
          const SizedBox(height: 16),
        
        // Review list
        FutureBuilder<List<Review>>(
          future: _reviewsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting && _loadedReviews.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 32.0),
                  child: CircularProgressIndicator(),
                ),
              );
            }

            List<Review> reviews = _loadedReviews;
            if (snapshot.hasData && _page == 1) {
              reviews = snapshot.data!;
              _loadedReviews = reviews;
            }
            
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32.0),
                  child: Column(
                    children: [
                      const Icon(Icons.error_outline, size: 48, color: Colors.red),
                      const SizedBox(height: 16),
                      Text('Failed to load reviews: ${snapshot.error}'),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _page = 1;
                            _reviewsFuture = _fetchReviews();
                          });
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              );
            }
            
            if (reviews.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32.0),
                  child: Column(
                    children: [
                      Icon(Icons.rate_review_outlined, 
                        size: 48, 
                        color: theme.colorScheme.primary.withValues(alpha: 0.5)),
                      const SizedBox(height: 16),
                      const Text('No reviews yet for this product'),
                    ],
                  ),
                ),
              );
            }
            
            return ListView.builder(
              physics: const NeverScrollableScrollPhysics(),
              shrinkWrap: true,
              controller: _scrollController,
              itemCount: reviews.length + (_hasMoreReviews ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == reviews.length) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16.0),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }
                
                final review = reviews[index];
                return _buildReviewCard(review, isLoggedIn, userId, authState.token, theme);
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildReviewCard(
    Review review, 
    bool isLoggedIn, 
    String? userId,
    String? token,
    ThemeData theme,
  ) {
    final bool canEdit = isLoggedIn && userId == review.userId;
    final formattedDate = _formatReviewDate(review.createdAt);
    final bool isVerifiedPurchase = review.isVerifiedPurchase;
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // User info and date
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.2),
                  foregroundColor: theme.colorScheme.primary,
                  child: Text(review.userName.isNotEmpty 
                      ? review.userName[0].toUpperCase() 
                      : '?'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        review.userName,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        formattedDate,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                // Verified purchase badge
                if (isVerifiedPurchase)
                  Tooltip(
                    message: 'Verified Purchase',
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8, 
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.green.shade200),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_user, 
                            size: 14, 
                            color: Colors.green.shade700,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Verified',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.green.shade700,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            // Rating display
            Row(
              children: List.generate(
                5,
                (index) => Icon(
                  index < review.rating 
                      ? Icons.star 
                      : Icons.star_border,
                  color: Colors.amber,
                  size: 18,
                ),
              ),
            ),
            
            const SizedBox(height: 12),
            
            // Review title (if available)
            if (review.title.isNotEmpty)
              Text(
                review.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              
            if (review.title.isNotEmpty)
              const SizedBox(height: 8),
              
            // Review content
            Text(
              review.comment,
              style: theme.textTheme.bodyMedium,
            ),
            
            const SizedBox(height: 16),
            
            // Action buttons
            Row(
              children: [
                // Helpful button
                if (!canEdit)
                  _buildHelpfulButton(review, isLoggedIn, token),
                  
                const Spacer(),
                
                // Edit/Delete buttons for the review author
                if (canEdit) ...[
                  TextButton.icon(
                    onPressed: () => _editReview(review),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit'),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: () => _deleteReview(review, token),
                    icon: const Icon(Icons.delete_outlined, size: 16),
                    label: Text('Delete', style: TextStyle(
                      color: theme.colorScheme.error,
                    )),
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

  Widget _buildHelpfulButton(Review review, bool isLoggedIn, String? token) {
    return TextButton.icon(
      onPressed: isLoggedIn && token != null ? () => _markHelpful(review, token) : null,
      icon: Icon(
        review.isHelpful ? Icons.thumb_up : Icons.thumb_up_outlined,
        size: 16,
      ),
      label: Text('Helpful (${review.helpfulCount})'),
      style: TextButton.styleFrom(
        foregroundColor: review.isHelpful
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
      ),
    );
  }

 Future<void> _markHelpful(Review review, String token) async {
  try {
    final reviewService = await _reviewServiceFuture;
    await reviewService.markReviewHelpful(review.id, !review.isHelpful, token);
    
    // Refresh reviews after marking as helpful
    if (mounted) {
      setState(() {
        _reviewsFuture = _fetchReviews();
      });
    }
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to mark review as helpful: $e')),
      );
    }
  }
}
  Future<void> _editReview(Review review) async {
    // Navigate to edit review screen or show edit dialog
    // Implementation depends on your app's navigation structure
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Edit review functionality to be implemented')),
    );
  }

  Future<void> _deleteReview(Review review, String? token) async {
    if (token == null) return;
    
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Review'),
        content: const Text(
          'Are you sure you want to delete your review? This action cannot be undone.'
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
    
    try {
      final reviewService = await _reviewServiceFuture;
      await reviewService.deleteReview(review.id, token);
      
      // Refresh reviews and stats after deletion
      setState(() {
        _reviewsFuture = _fetchReviews();
        _reviewStatsFuture = reviewService.getReviewStats(widget.productId);
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Review deleted successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete review: $e')),
        );
      }
    }
  }

  void _showFilterDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Filter & Sort Reviews',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Sort options
                  const Text(
                    'Sort by',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  RadioListTile<String>(
                    title: const Text('Most Recent'),
                    value: 'newest',
                    groupValue: _sortBy,
                    onChanged: (value) {
                      setState(() {
                        _sortBy = value!;
                      });
                    },
                  ),
                  RadioListTile<String>(
                    title: const Text('Highest Rating'),
                    value: 'highest',
                    groupValue: _sortBy,
                    onChanged: (value) {
                      setState(() {
                        _sortBy = value!;
                      });
                    },
                  ),
                  RadioListTile<String>(
                    title: const Text('Lowest Rating'),
                    value: 'lowest',
                    groupValue: _sortBy,
                    onChanged: (value) {
                      setState(() {
                        _sortBy = value!;
                      });
                    },
                  ),
                  RadioListTile<String>(
                    title: const Text('Most Helpful'),
                    value: 'helpful',
                    groupValue: _sortBy,
                    onChanged: (value) {
                      setState(() {
                        _sortBy = value!;
                      });
                    },
                  ),
                  
                  // Filter options
                  CheckboxListTile(
                    title: const Text('Verified Purchases Only'),
                    value: _verifiedOnly,
                    onChanged: (value) {
                      setState(() {
                        _verifiedOnly = value!;
                      });
                    },
                  ),
                  
                  // Apply button
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          _applyFilters(
                            sortBy: _sortBy, 
                            verifiedOnly: _verifiedOnly,
                          );
                        },
                        child: const Text('Apply'),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
  
  String _getFilterSortText() {
    String text = 'Sort: ';
    
    switch (_sortBy) {
      case 'newest':
        text += 'Most Recent';
        break;
      case 'highest':
        text += 'Highest Rating';
        break;
      case 'lowest':
        text += 'Lowest Rating';
        break;
      case 'helpful':
        text += 'Most Helpful';
        break;
    }
    
    if (_verifiedOnly) {
      text += ' | Verified Only';
    }
    
    return text;
  }
  
  String _formatReviewDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inHours < 24) {
      if (difference.inMinutes < 60) {
        return '${difference.inMinutes} minute${difference.inMinutes == 1 ? '' : 's'} ago';
      } else {
        return '${difference.inHours} hour${difference.inHours == 1 ? '' : 's'} ago';
      }
    } else if (difference.inDays < 8) {
      return '${difference.inDays} day${difference.inDays == 1 ? '' : 's'} ago';
    } else if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      return '$weeks week${weeks == 1 ? '' : 's'} ago';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return '$months month${months == 1 ? '' : 's'} ago';
    } else {
      return DateFormat.yMMMd().format(date);
    }
  }
}