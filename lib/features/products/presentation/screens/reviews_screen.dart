import 'package:flutter/material.dart';
import 'package:zemen/features/products/data/models/review.dart';
import 'package:zemen/features/products/services/review_service.dart';
import 'package:zemen/features/products/presentation/widgets/rating_summary.dart';
import 'package:zemen/features/products/presentation/widgets/review_card.dart';
import 'package:zemen/features/products/presentation/widgets/review_form.dart';

/// Screen for displaying and managing product reviews
class ReviewsScreen extends StatefulWidget {
  /// ID of the product to show reviews for
  final String productId;
  
  /// Product name to show in the app bar
  final String productName;
  
  /// Current user's authentication token (null if not logged in)
  final String? authToken;
  
  /// Current user ID (null if not logged in)
  final String? userId;

  /// Constructor
  const ReviewsScreen({
    super.key,
    required this.productId,
    required this.productName,
    this.authToken,
    this.userId,
  });

  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen> {
  late final ReviewService _reviewService;
  
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';
  
  List<Review> _reviews = [];
  Map<String, dynamic> _reviewStats = {};
  
  Review? _userReview;
  final ScrollController _scrollController = ScrollController();
  
  bool get _isAuthenticated => widget.authToken != null && widget.userId != null;
  
  @override
  void initState() {
    super.initState();
    _initializeReviewService();
  }
  
  Future<void> _initializeReviewService() async {
    _reviewService = await ReviewService.create();
    _loadReviews();
  }
  
  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
  
  /// Load reviews and statistics from the API
  Future<void> _loadReviews() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });
    
    try {
      // Load review stats
      final stats = await _reviewService.getReviewStats(widget.productId);
      
      // Load reviews
      final reviews = await _reviewService.getProductReviews(widget.productId, limit: 50);
      
      // Find user's own review if they're logged in
      Review? userReview;
      if (_isAuthenticated) {
        userReview = reviews.firstWhere(
          (review) => review.userId == widget.userId, 
          orElse: () => Review(
            id: '',
            userId: '',
            productId: widget.productId,
            rating: 0,
            comment: '',
            userName: 'Anonymous',
            title: 'No Title',
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        );
      }
      
      setState(() {
        _reviewStats = stats;
        _reviews = reviews;
        _userReview = userReview;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _hasError = true;
        _errorMessage = 'Failed to load reviews: $e';
        _isLoading = false;
      });
    }
  }
  
  /// Show the review form in a bottom sheet
  void _showReviewForm() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.0)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.9,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              padding: EdgeInsets.fromLTRB(
                16.0, 16.0, 16.0, 
                16.0 + MediaQuery.of(context).viewInsets.bottom,
              ),
              child: ReviewForm(
                productId: widget.productId,
                authToken: widget.authToken!,
                existingReview: _userReview,
                onReviewSubmitted: _handleReviewSubmitted,
              ),
            );
          },
        );
      },
    );
  }
  
  /// Handle when a review is submitted or edited
  void _handleReviewSubmitted(Review review) {
    setState(() {
      // If this is a new review
      if (_userReview == null) {
        _reviews.insert(0, review);
        _userReview = review;
        
        // Update stats
        final reviewCount = _reviewStats['reviewCount'] as int? ?? 0;
        _reviewStats['reviewCount'] = reviewCount + 1;
        
        final ratingKey = review.rating.toInt().toString();
        final ratingCounts = _reviewStats['ratingCounts'] as Map<String, dynamic>? ?? {};
        ratingCounts[ratingKey] = (ratingCounts[ratingKey] as int? ?? 0) + 1;
        
        // Recalculate average
        double sum = 0;
        int count = 0;
        ratingCounts.forEach((key, value) {
          sum += int.parse(key) * (value as int);
          count += value;
        });
        _reviewStats['averageRating'] = count > 0 ? sum / count : 0.0;
      } 
      // If updating existing review
      else {
        // Find and replace the existing review
        final index = _reviews.indexWhere((r) => r.id == review.id);
        if (index >= 0) {
          _reviews[index] = review;
        }
        _userReview = review;
      }
    });
  }
  
  /// Handle when a review is deleted
  void _handleReviewDeleted(Review review) {
    setState(() {
      _reviews.removeWhere((r) => r.id == review.id);
      
      if (_userReview?.id == review.id) {
        _userReview = null;
      }
      
      // Update stats
      final reviewCount = _reviewStats['reviewCount'] as int? ?? 0;
      _reviewStats['reviewCount'] = reviewCount - 1;
      
      final ratingKey = review.rating.toInt().toString();
      final ratingCounts = _reviewStats['ratingCounts'] as Map<String, dynamic>? ?? {};
      if (ratingCounts.containsKey(ratingKey)) {
        ratingCounts[ratingKey] = (ratingCounts[ratingKey] as int? ?? 0) - 1;
        if ((ratingCounts[ratingKey] as int) < 0) {
          ratingCounts[ratingKey] = 0;
        }
      }
      
      // Recalculate average
      double sum = 0;
      int count = 0;
      ratingCounts.forEach((key, value) {
        sum += int.parse(key) * (value as int);
        count += value;
      });
      _reviewStats['averageRating'] = count > 0 ? sum / count : 0.0;
    });
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Reviews for ${widget.productName}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadReviews,
            tooltip: 'Refresh reviews',
          ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: _isAuthenticated && _userReview == null
          ? FloatingActionButton.extended(
              onPressed: _showReviewForm,
              icon: const Icon(Icons.rate_review),
              label: const Text('Write a Review'),
            )
          : null,
    );
  }
  
  /// Build the main body of the screen
  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }
    
    if (_hasError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _errorMessage,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16.0),
            ElevatedButton(
              onPressed: _loadReviews,
              child: const Text('Try Again'),
            ),
          ],
        ),
      );
    }
    
    final averageRating = _reviewStats['averageRating'] as double? ?? 0.0;
    final reviewCount = _reviewStats['reviewCount'] as int? ?? 0;
    
    final ratingCountsData = _reviewStats['ratingCounts'] as Map<String, dynamic>? ?? {};
    final ratingCounts = Map<String, int>.fromEntries(
      ratingCountsData.entries.map((e) => MapEntry(e.key, e.value as int)),
    );
    
    return RefreshIndicator(
      onRefresh: _loadReviews,
      child: Column(
        children: [
          // User review banner - if user has already reviewed
          if (_isAuthenticated && _userReview != null)
            Container(
              padding: const EdgeInsets.all(12.0),
              color: Theme.of(context).colorScheme.surface,
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 12.0),
                  Expanded(
                    child: Text(
                      'You have already reviewed this product',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  TextButton(
                    onPressed: _showReviewForm,
                    child: const Text('Edit'),
                  ),
                ],
              ),
            ),
            
          Expanded(
            child: _reviews.isEmpty && reviewCount == 0
                ? _buildEmptyState()
                : _buildReviewsList(averageRating, reviewCount, ratingCounts),
          ),
        ],
      ),
    );
  }
  
  /// Build empty state when no reviews exist
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.rate_review_outlined,
            size: 72.0,
            color: Theme.of(context).colorScheme.onSurface.withAlpha((0.3 * 255).toInt()),
          ),
          const SizedBox(height: 16.0),
          Text(
            'No reviews yet',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8.0),
          Text(
            'Be the first to review this product',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurface.withAlpha((0.7 * 255).toInt()),
            ),
          ),
          if (_isAuthenticated && _userReview == null) ...[
            const SizedBox(height: 24.0),
            ElevatedButton.icon(
              onPressed: _showReviewForm,
              icon: const Icon(Icons.edit),
              label: const Text('Write a Review'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24.0,
                  vertical: 12.0,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
  
  /// Build the list of reviews with the summary at the top
  Widget _buildReviewsList(
    double averageRating,
    int reviewCount,
    Map<String, int> ratingCounts,
  ) {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.only(bottom: 80.0), // Extra space for FAB
      itemCount: _reviews.length + 1, // +1 for the summary at the top
      itemBuilder: (context, index) {
        if (index == 0) {
          // First item is the rating summary
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: RatingSummary(
              averageRating: averageRating,
              reviewCount: reviewCount,
              ratingCounts: ratingCounts,
            ),
          );
        }
        
        // Rest are the reviews
        final reviewIndex = index - 1;
        final review = _reviews[reviewIndex];
        
        final isUserReview = _isAuthenticated && review.userId == widget.userId;
        
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: ReviewCard(
            review: review,
            isAuthenticated: _isAuthenticated,
            authToken: widget.authToken,
            canEdit: isUserReview,
            onReviewEdited: (review) => _showReviewForm(),
            onReviewDeleted: () => _handleReviewDeleted(review),
          ),
        );
      },
    );
  }
}