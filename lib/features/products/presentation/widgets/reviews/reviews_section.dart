import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/products/services/review_service.dart';
import 'package:zemen/features/products/presentation/widgets/reviews/reviews_summary.dart';
import 'package:zemen/features/products/presentation/widgets/reviews/review_item.dart';

/// A comprehensive widget for displaying product reviews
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
  // Initialize with empty data
  late Future<Map<String, dynamic>> _reviewStatsFuture = Future.value({
    'averageRating': 3.5,
    'totalReviews': 210,
  });
  
  // Sample review data - expanded to show multiple reviews for horizontal scrolling
  final List<Map<String, dynamic>> _sampleReviews = [
    {
      'id': '1',
      'userName': 'Ash M.',
      'rating': 5.0,
      'date': 'May 05, 2025',
      'comment': 'Love😍 #FNSweepstakes',
      'helpfulVotes': 9,
      'fitType': 'True to Size',
      'sizePurchased': '0',
      'reviewTag': '#FNSWEEPSTAKES',
    },
    {
      'id': '2',
      'userName': 'Sarah K.',
      'rating': 4.0,
      'date': 'April 28, 2025',
      'comment': 'Great fit and really comfortable. The material is high quality.',
      'helpfulVotes': 5,
      'fitType': 'True to Size',
      'sizePurchased': 'S',
    },
    {
      'id': '3',
      'userName': 'Michael T.',
      'rating': 3.0,
      'date': 'April 15, 2025',
      'comment': 'Nice but runs a bit small. Order one size up.',
      'helpfulVotes': 12,
      'fitType': 'Runs Small',
      'sizePurchased': 'M',
    },
  ];
  
  final PageController _pageController = PageController();
  int _currentReviewPage = 0;
  
  @override
  void initState() {
    super.initState();
    _reviewServiceFuture = ReviewService.create();
    _initReviewData();
  }
  
  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }
  
  Future<void> _initReviewData() async {
    final reviewService = await _reviewServiceFuture;
    
    setState(() {
      _reviewStatsFuture = reviewService.getReviewStats(widget.productId);
    });
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    
    return FutureBuilder<Map<String, dynamic>>(
      future: _reviewStatsFuture,
      builder: (context, snapshot) {
        double rating = 3.5; // Default value matching the image
        int reviewCount = 210; // Default value matching the image
        
        if (snapshot.hasData) {
          rating = snapshot.data!['averageRating'] ?? rating;
          reviewCount = snapshot.data!['totalReviews'] ?? reviewCount;
        }
        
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
                child: Text('See all ${reviewCount} reviews'),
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