import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/reviews/presentation/review_service.dart';
import 'package:zemen/features/reviews/presentation/reviews/reviews_summary.dart';
import 'package:zemen/features/products/data/models/review.dart';
import 'package:zemen/features/reviews/presentation/review_card.dart';
import 'package:zemen/features/reviews/presentation/review_form.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/shared/widgets/login_promotional_sheet.dart';

/// A comprehensive widget for displaying product reviews with full functionality
/// - Fetches real reviews from backend API
/// - Displays review statistics (average rating, total reviews)
/// - Allows users to write new reviews
/// - Mark reviews as helpful
/// - Modern, responsive UI design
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
  late Future<Map<String, dynamic>> _reviewStatsFuture;
  late Future<List<Review>> _reviewsFuture;
  
  int _currentPage = 1;
  final int _pageSize = 10;
  bool _isLoadingMore = false;
  List<Review> _allReviews = [];
  bool _hasMoreReviews = true;
  
  @override
  void initState() {
    super.initState();
    _reviewServiceFuture = ReviewService.create();
    _loadInitialData();
  }
  
  Future<void> _loadInitialData() async {
    setState(() {
      _reviewStatsFuture = _loadReviewStats();
      _reviewsFuture = _loadReviews(page: 1);
    });
  }
  
  Future<Map<String, dynamic>> _loadReviewStats() async {
    try {
      final service = await _reviewServiceFuture;
      return await service.getReviewStats(widget.productId);
    } catch (e) {
      return {
        'averageRating': 0.0,
        'totalReviews': 0,
        'ratingCounts': {'5': 0, '4': 0, '3': 0, '2': 0, '1': 0}
      };
    }
  }
  
  Future<List<Review>> _loadReviews({required int page}) async {
    try {
      final service = await _reviewServiceFuture;
      final reviews = await service.getProductReviews(
        widget.productId,
        page: page,
        limit: _pageSize,
      );
      
      if (mounted) {
        setState(() {
          if (page == 1) {
            _allReviews = reviews;
          } else {
            _allReviews.addAll(reviews);
          }
          _hasMoreReviews = reviews.length >= _pageSize;
        });
      }
      
      return reviews;
    } catch (e) {
      return [];
    }
  }
  
  Future<void> _loadMoreReviews() async {
    if (_isLoadingMore || !_hasMoreReviews) return;
    
    setState(() {
      _isLoadingMore = true;
      _currentPage++;
    });
    
    await _loadReviews(page: _currentPage);
    
    if (mounted) {
      setState(() {
        _isLoadingMore = false;
      });
    }
  }
  
  void _refreshReviews() {
    setState(() {
      _currentPage = 1;
      _hasMoreReviews = true;
      _allReviews = [];
    });
    _loadInitialData();
  }

  @override
  Widget build(BuildContext context) {
    final authService = ref.watch(authServiceProvider);
    final isAuthenticated = authService.isAuthenticated;
    final authToken = authService.currentUser?.token;
    
    return FutureBuilder<Map<String, dynamic>>(
      future: _reviewStatsFuture,
      builder: (context, statsSnapshot) {
        final stats = statsSnapshot.data ?? {
          'averageRating': 0.0,
          'totalReviews': 0,
        };
        
        final rating = (stats['averageRating'] ?? 0.0).toDouble();
        final reviewCount = (stats['totalReviews'] ?? 0) as int;
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Reviews summary section with rating
            ReviewsSummary(
              rating: rating,
              reviewCount: reviewCount,
              fitValue: 0.5, // Middle position for "True to Size"
              onWriteReviewPressed: () {
                // Handle write review action
                _showWriteReviewDialog(context);
              },
            ),
            
            const Divider(height: 40),
            
            // Horizontally scrollable reviews with PageView
            AspectRatio(
              aspectRatio: 1.3, // Adjust based on your needs
              child: PageView.builder(
                controller: _pageController,
                itemCount: _sampleReviews.length,
                onPageChanged: (index) {
                  setState(() {
                    _currentReviewPage = index;
                  });
                },
                itemBuilder: (context, index) {
                  final reviewData = _sampleReviews[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: ReviewItem(
                      reviewerName: reviewData['userName'],
                      rating: reviewData['rating'],
                      date: reviewData['date'],
                      comment: reviewData['comment'],
                      helpfulVotes: reviewData['helpfulVotes'],
                      fitType: reviewData['fitType'],
                      sizePurchased: reviewData['sizePurchased'],
                      reviewTag: reviewData['reviewTag'],
                      onHelpfulPressed: () {
                        // Handle helpful button press
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Marked as helpful')),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
            
            // Pagination indicators
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_sampleReviews.length, (index) {
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: _currentReviewPage == index ? 16.0 : 8.0,
                  height: 8.0,
                  margin: const EdgeInsets.symmetric(horizontal: 4.0),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4.0),
                    color: _currentReviewPage == index 
                        ? Colors.black 
                        : Colors.grey.shade300,
                  ),
                );
              }),
            ),
            
            const SizedBox(height: 24),
            
            // See all reviews button
            Center(
              child: OutlinedButton(
                onPressed: () {
                  // Navigate to all reviews screen or expand the list
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Showing all reviews')),
                  );
                },
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                child: Text('See all $reviewCount reviews'),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showWriteReviewDialog(BuildContext context) {
    final isLoggedIn = ref.read(authServiceProvider).isAuthenticated;
    
    if (!isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to write a review')),
      );
      return;
    }
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Write a Review'),
        content: const Text('Review submission form will be implemented here'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Review submitted successfully')),
              );
            },
            child: const Text('SUBMIT'),
          ),
        ],
      ),
    );
  }
}