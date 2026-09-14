import 'package:zemen/core/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/features/reviews/presentation/review_service.dart';
import 'package:zemen/features/reviews/presentation/rating_summary.dart';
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
  const ReviewsSection({super.key, required this.productId});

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
        'ratingCounts': {'5': 0, '4': 0, '3': 0, '2': 0, '1': 0},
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

  /// Show dialog to edit an existing review
  Future<void> _showEditReviewDialog(Review existingReview) async {
    // Get token from TokenStorage
    final token = await TokenStorage.getAccessToken();
    if (token == null || token.isEmpty) {
      if (mounted) {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (context) => const LoginPromotionalSheet(),
        );
      }
      return;
    }

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => DraggableScrollableSheet(
            initialChildSize: 0.9,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            builder:
                (context, scrollController) => Container(
                  decoration: BoxDecoration(
                    color: AppDesignSystem.surface,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(AppDesignSystem.radiusLG),
                    ),
                  ),
                  child: Column(
                    children: [
                      // Handle bar
                      Container(
                        margin: EdgeInsets.symmetric(
                          vertical: AppDesignSystem.spaceSM,
                        ),
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppDesignSystem.outline,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      // Header
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppDesignSystem.spaceMD,
                          vertical: AppDesignSystem.spaceXS,
                        ),
                        child: Row(
                          children: [
                            Text(
                              'Edit Your Review',
                              style: AppDesignSystem.headlineSmall.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      // Review form with existing review data
                      Expanded(
                        child: SingleChildScrollView(
                          controller: scrollController,
                          padding: EdgeInsets.all(AppDesignSystem.spaceMD),
                          child: ReviewForm(
                            productId: widget.productId,
                            authToken: token,
                            existingReview: existingReview,
                            onReviewSubmitted: (review) async {
                              Navigator.pop(context);

                              // Add a small delay to allow backend to process
                              await Future.delayed(
                                const Duration(milliseconds: 500),
                              );

                              // Force a complete refresh
                              if (mounted) {
                                setState(() {
                                  _currentPage = 1;
                                  _hasMoreReviews = true;
                                  _allReviews = [];
                                  _reviewStatsFuture = _loadReviewStats();
                                  _reviewsFuture = _loadReviews(page: 1);
                                });
                              }

                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: const Text(
                                      'Review updated successfully!',
                                    ),
                                    backgroundColor: AppDesignSystem.success,
                                  ),
                                );
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authServiceProvider);
    final isAuthenticated = authState.isAuthenticated;
    final authToken = authState.token;
    final currentUserId = authState.user?.id; // Get current user ID

    return FutureBuilder<Map<String, dynamic>>(
      future: _reviewStatsFuture,
      builder: (context, statsSnapshot) {
        final stats =
            statsSnapshot.data ?? {'averageRating': 0.0, 'totalReviews': 0};

        final rating = (stats['averageRating'] ?? 0.0).toDouble();
        final reviewCount = (stats['totalReviews'] ?? 0) as int;

        return Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.64),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.black.withValues(alpha: 0.07)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Reviews summary header
              ReviewsSummary(
                rating: rating,
                reviewCount: reviewCount,
                fitValue: 0.5,
                onWriteReviewPressed:
                    () => _showWriteReviewDialog(
                      context,
                      isAuthenticated,
                      authToken,
                    ),
              ),

              SizedBox(height: AppDesignSystem.spaceMD),

              // A distribution gives shoppers the context behind the average.
              // It prevents a few recently displayed reviews from skewing their
              // impression of the product.
              RatingSummary(
                averageRating: rating,
                reviewCount: reviewCount,
                ratingCounts: _ratingCountsFrom(stats['ratingCounts']),
              ),

              SizedBox(height: AppDesignSystem.spaceLG),

              // Reviews list
              FutureBuilder<List<Review>>(
                future: _reviewsFuture,
                builder: (context, reviewsSnapshot) {
                  if (reviewsSnapshot.connectionState ==
                      ConnectionState.waiting) {
                    return Center(
                      child: Padding(
                        padding: EdgeInsets.all(AppDesignSystem.spaceLG),
                        child: const CircularProgressIndicator(),
                      ),
                    );
                  }

                  if (_allReviews.isEmpty) {
                    return SizedBox(
                      width: double.infinity,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.rate_review_outlined,
                              size: 48,
                              color: AppDesignSystem.warmBrown.withValues(
                                alpha: 0.55,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No reviews yet',
                              style: AppDesignSystem.titleSmall.copyWith(
                                color: AppDesignSystem.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Be the first to review this product!',
                              style: AppDesignSystem.bodySmall.copyWith(
                                color: AppDesignSystem.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return Column(
                    children: [
                      // Reviews list
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _allReviews.length,
                        separatorBuilder:
                            (context, index) =>
                                SizedBox(height: AppDesignSystem.spaceMD),
                        itemBuilder: (context, index) {
                          try {
                            final review = _allReviews[index];

                            // Safety check for review data
                            if (review.id.isEmpty || review.userId.isEmpty) {
                              return const SizedBox.shrink();
                            }

                            // Check if the current user owns this review
                            final canEdit =
                                currentUserId != null &&
                                currentUserId.isNotEmpty &&
                                review.userId == currentUserId;

                            return ReviewCard(
                              review: review,
                              isAuthenticated: isAuthenticated,
                              canEdit: canEdit,
                              authToken:
                                  null, // Token will be fetched when needed
                              onReviewEdited: (reviewToEdit) {
                                _showEditReviewDialog(reviewToEdit);
                              },
                              onReviewDeleted: () {
                                _refreshReviews();
                              },
                              onActionComplete: _refreshReviews,
                            );
                          } catch (e) {
                            // Log error and return empty widget to prevent crash
                            AppLogger.debug('Error building review card: $e');
                            return Card(
                              color: AppDesignSystem.error.withValues(
                                alpha: 0.1,
                              ),
                              child: Padding(
                                padding: EdgeInsets.all(
                                  AppDesignSystem.spaceMD,
                                ),
                                child: Text(
                                  'Error loading review',
                                  style: TextStyle(
                                    color: AppDesignSystem.error,
                                  ),
                                ),
                              ),
                            );
                          }
                        },
                      ),

                      // Load more button
                      if (_hasMoreReviews) ...[
                        SizedBox(height: AppDesignSystem.spaceLG),
                        Center(
                          child:
                              _isLoadingMore
                                  ? const CircularProgressIndicator()
                                  : OutlinedButton.icon(
                                    onPressed: _loadMoreReviews,
                                    icon: const Icon(Icons.expand_more),
                                    label: const Text('Load More Reviews'),
                                    style: OutlinedButton.styleFrom(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: AppDesignSystem.spaceLG,
                                        vertical: AppDesignSystem.spaceSM,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppDesignSystem.radiusFull,
                                        ),
                                      ),
                                    ),
                                  ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showWriteReviewDialog(
    BuildContext context,
    bool isAuthenticated,
    String? authToken,
  ) async {
    // Supabase is the source of truth for a valid review session. The
    // Riverpod profile state can briefly be loading after app restoration,
    // even though the authenticated Supabase session is already available.
    final session = Supabase.instance.client.auth.currentSession;
    final token =
        session?.accessToken ??
        authToken ??
        await TokenStorage.getAccessToken();
    final hasValidSession =
        token != null &&
        token.isNotEmpty &&
        (isAuthenticated || session != null);

    if (!context.mounted) return;

    if (!hasValidSession) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => const LoginPromotionalSheet(),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => DraggableScrollableSheet(
            initialChildSize: 0.9,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            builder:
                (context, scrollController) => Container(
                  decoration: BoxDecoration(
                    color: AppDesignSystem.surface,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(AppDesignSystem.radiusLG),
                    ),
                  ),
                  child: Column(
                    children: [
                      // Handle bar
                      Container(
                        margin: EdgeInsets.symmetric(
                          vertical: AppDesignSystem.spaceSM,
                        ),
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppDesignSystem.outline,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      // Header
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppDesignSystem.spaceMD,
                          vertical: AppDesignSystem.spaceXS,
                        ),
                        child: Row(
                          children: [
                            Text(
                              'Write a Review',
                              style: AppDesignSystem.headlineSmall.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      // Review form
                      Expanded(
                        child: SingleChildScrollView(
                          controller: scrollController,
                          padding: EdgeInsets.all(AppDesignSystem.spaceMD),
                          child: ReviewForm(
                            productId: widget.productId,
                            authToken: token,
                            onReviewSubmitted: (review) async {
                              Navigator.pop(context);

                              // Add a small delay to allow backend to process
                              await Future.delayed(
                                const Duration(milliseconds: 500),
                              );

                              // Force a complete refresh
                              if (mounted) {
                                setState(() {
                                  _currentPage = 1;
                                  _hasMoreReviews = true;
                                  _allReviews = [];
                                  _reviewStatsFuture = _loadReviewStats();
                                  _reviewsFuture = _loadReviews(page: 1);
                                });
                              }

                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: const Text(
                                      'Review submitted successfully!',
                                    ),
                                    backgroundColor: AppDesignSystem.success,
                                  ),
                                );
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
          ),
    );
  }

  Map<String, int> _ratingCountsFrom(dynamic rawCounts) {
    final counts = <String, int>{
      for (var rating = 1; rating <= 5; rating++) '$rating': 0,
    };
    if (rawCounts is Map) {
      for (final entry in rawCounts.entries) {
        final value = entry.value;
        counts[entry.key.toString()] =
            value is num ? value.toInt() : int.tryParse('$value') ?? 0;
      }
    }
    return counts;
  }
}
