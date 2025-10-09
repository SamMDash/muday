import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:sqflite/sqflite.dart';
import 'package:zemen/features/products/data/models/review.dart';
import 'package:zemen/core/services/database/offline_storage_service.dart';
import 'package:logger/logger.dart';
import 'package:zemen/app/config/config.dart';

final logger = Logger();

/// Service for managing product reviews
class ReviewService {
  /// HTTP client
  final http.Client _client;

  /// Offline storage service
  final OfflineStorageService _offlineStorageService;

  /// Factory constructor to handle async initialization
  static Future<ReviewService> create({
    String? baseUrl,
    http.Client? client,
    OfflineStorageService? offlineStorageService,
  }) async {
    final service = ReviewService._internal(
      baseUrl: baseUrl,
      client: client,
      offlineStorageService:
          offlineStorageService ?? await OfflineStorageService.getInstance(),
    );
    return service;
  }

  /// Private internal constructor
  ReviewService._internal({
    required String? baseUrl,
    required http.Client? client,
    required OfflineStorageService offlineStorageService,
  }) : _client = client ?? http.Client(),
       _offlineStorageService = offlineStorageService;

  /// Get reviews for a specific product
  Future<List<Review>> getProductReviews(
    String productId, {
    int page = 1,
    int limit = 10,
  }) async {
    try {
      // Check if we're online
      bool isOnline = await _offlineStorageService.isOnline();

      if (isOnline) {
        final response = await _client.get(
          Uri.parse(
            '${ApiConfig.apiUrl}/products/$productId/reviews?page=$page&limit=$limit',
          ),
          headers: {'Content-Type': 'application/json'},
        );

        if (response.statusCode == 200) {
          final Map<String, dynamic> data = jsonDecode(response.body);
          final List<dynamic> reviewsJson = data['reviews'];
          final List<Review> reviews =
              reviewsJson.map((json) => Review.fromJson(json)).toList();

          // Save reviews to offline storage
          await _saveReviewsOffline(reviews);

          return reviews;
        } else {
          // If API request fails, try to get data from offline storage
          return await _getOfflineReviews(productId);
        }
      } else {
        // If offline, get data from local storage
        return await _getOfflineReviews(productId);
      }
    } catch (e) {
      logger.e('Error fetching product reviews: $e');
      // Try to get from offline storage as fallback
      return await _getOfflineReviews(productId);
    }
  }

  /// Get review statistics for a product
  Future<Map<String, dynamic>> getReviewStats(String productId) async {
    try {
      // Check if we're online
      bool isOnline = await _offlineStorageService.isOnline();

      if (isOnline) {
        final response = await _client.get(
          Uri.parse('${ApiConfig.apiUrl}/products/$productId/reviews/stats'),
          headers: {'Content-Type': 'application/json'},
        );

        if (response.statusCode == 200) {
          final Map<String, dynamic> data = jsonDecode(response.body);

          // Save stats to offline storage
          await _saveReviewStatsOffline(productId, data);

          return data;
        } else {
          // If API request fails, try to get data from offline storage
          return await _getOfflineReviewStats(productId);
        }
      } else {
        // If offline, get data from local storage
        return await _getOfflineReviewStats(productId);
      }
    } catch (e) {
      logger.e('Error fetching review statistics: $e');
      // Try to get from offline storage as fallback
      return await _getOfflineReviewStats(productId);
    }
  }

  /// Submit a new review
  Future<Review> submitReview({
    required String productId,
    required String title,
    required String comment,
    required double rating,
    required String token,
  }) async {
    try {
      // Check if we're online
      bool isOnline = await _offlineStorageService.isOnline();

      if (isOnline) {
        final response = await _client.post(
          Uri.parse('${ApiConfig.apiUrl}/reviews'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'productId': productId,
            'title': title,
            'comment': comment,
            'rating': rating,
          }),
        );

        if (response.statusCode == 201) {
          final Map<String, dynamic> data = jsonDecode(response.body);
          final Review review = Review.fromJson(data);

          // Save the new review to offline storage
          await _saveReviewsOffline([review]);

          return review;
        } else {
          // Log the error response for debugging
          final errorBody = response.body;
          logger.e(
            'Failed to submit review. Status: ${response.statusCode}, Body: $errorBody',
          );

          // Try to parse error message from response
          String errorMessage =
              'Failed to submit review (${response.statusCode})';
          try {
            final errorData = jsonDecode(errorBody);
            if (errorData['message'] != null) {
              errorMessage = errorData['message'];
            } else if (errorData['errors'] != null) {
              errorMessage = errorData['errors'].toString();
            }
          } catch (e) {
            // If JSON parsing fails, use the raw body
            if (errorBody.isNotEmpty) {
              errorMessage = errorBody;
            }
          }

          throw Exception(errorMessage);
        }
      } else {
        // If offline, queue the review for later submission
        final reviewData = {
          'productId': productId,
          'title': title,
          'comment': comment,
          'rating': rating,
        };

        await _offlineStorageService.addToSyncQueue(
          entityType: 'review',
          entityId: 'pending_${DateTime.now().millisecondsSinceEpoch}',
          operation: 'create',
          data: reviewData,
        );

        // Return a pending review object
        return Review(
          id: 'pending_${DateTime.now().millisecondsSinceEpoch}',
          userId: 'pending_user',
          userName: 'You (Pending)',
          productId: productId,
          rating: rating,
          title: title,
          comment: comment,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          helpfulCount: 0,
          isHelpful: false,
        );
      }
    } catch (e) {
      logger.e('Error submitting review: $e');
      throw Exception('Failed to submit review: $e');
    }
  }

  /// Edit an existing review
  Future<Review> editReview({
    required String reviewId,
    required String title,
    required String comment,
    required double rating,
    required String token,
  }) async {
    try {
      // Check if we're online
      bool isOnline = await _offlineStorageService.isOnline();

      if (isOnline) {
        final response = await _client.put(
          Uri.parse('${ApiConfig.apiUrl}/reviews/$reviewId'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'title': title,
            'comment': comment,
            'rating': rating,
          }),
        );

        if (response.statusCode == 200) {
          final Map<String, dynamic> data = jsonDecode(response.body);
          final Review review = Review.fromJson(data);

          // Update the review in offline storage
          await _saveReviewsOffline([review]);

          return review;
        } else {
          throw Exception('Failed to edit review: ${response.statusCode}');
        }
      } else {
        // If offline, queue the review update for later
        final reviewData = {
          'reviewId': reviewId,
          'title': title,
          'comment': comment,
          'rating': rating,
        };

        await _offlineStorageService.addToSyncQueue(
          entityType: 'review',
          entityId: reviewId,
          operation: 'update',
          data: reviewData,
        );

        // Return a pending review object
        return Review(
          id: reviewId,
          userId: 'pending_user',
          userName: 'You (Pending)',
          productId: 'pending_product',
          rating: rating,
          title: title,
          comment: comment,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          helpfulCount: 0,
          isHelpful: false,
        );
      }
    } catch (e) {
      logger.e('Error editing review: $e');
      throw Exception('Failed to edit review: $e');
    }
  }

  /// Mark a review as helpful or not
  Future<void> markReviewHelpful(
    String reviewId,
    bool isHelpful,
    String token,
  ) async {
    try {
      final response = await _client.post(
        Uri.parse('${ApiConfig.apiUrl}/reviews/$reviewId/helpful'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'isHelpful': isHelpful}),
      );

      if (response.statusCode != 200) {
        throw Exception(
          'Failed to mark review as helpful: ${response.statusCode}',
        );
      }
    } catch (e) {
      logger.e('Error marking review as helpful: $e');
      throw Exception('Failed to mark review as helpful: $e');
    }
  }

  /// Delete a review
  Future<void> deleteReview(String reviewId, String token) async {
    try {
      final response = await _client.delete(
        Uri.parse('${ApiConfig.apiUrl}/reviews/$reviewId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to delete review: ${response.statusCode}');
      }
    } catch (e) {
      logger.e('Error deleting review: $e');
      throw Exception('Failed to delete review: $e');
    }
  }

  /// Reply to a review (creates a moderator/owner reply)
  Future<void> replyToReview(
    String reviewId,
    String comment,
    String token,
  ) async {
    try {
      final response = await _client.post(
        Uri.parse('${ApiConfig.apiUrl}/reviews/$reviewId/reply'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'comment': comment}),
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception('Failed to reply to review: ${response.statusCode}');
      }
    } catch (e) {
      logger.e('Error replying to review: $e');
      throw Exception('Failed to reply to review: $e');
    }
  }

  /// Report a review for moderation
  Future<void> reportReview(
    String reviewId,
    String reason,
    String token,
  ) async {
    try {
      final response = await _client.post(
        Uri.parse('${ApiConfig.apiUrl}/reviews/$reviewId/report'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'reason': reason}),
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception('Failed to report review: ${response.statusCode}');
      }
    } catch (e) {
      logger.e('Error reporting review: $e');
      throw Exception('Failed to report review: $e');
    }
  }

  // Define missing methods for offline storage operations
  Future<void> _saveReviewsOffline(List<Review> reviews) async {
    try {
      // Create review tables if they don't exist
      await _offlineStorageService.executeQuery('''
        CREATE TABLE IF NOT EXISTS reviews(
          id TEXT PRIMARY KEY,
          userId TEXT NOT NULL,
          userName TEXT NOT NULL,
          productId TEXT NOT NULL,
          rating REAL NOT NULL,
          title TEXT NOT NULL,
          comment TEXT NOT NULL,
          userImage TEXT,
          createdAt TEXT NOT NULL,
          updatedAt TEXT NOT NULL,
          helpfulCount INTEGER NOT NULL,
          isHelpful INTEGER NOT NULL,
          isVerifiedPurchase INTEGER NOT NULL,
          data TEXT NOT NULL,
          lastUpdated INTEGER NOT NULL
        )
      ''');

      // Create mapping table for product reviews
      await _offlineStorageService.executeQuery('''
        CREATE TABLE IF NOT EXISTS product_reviews(
          productId TEXT NOT NULL,
          reviewId TEXT NOT NULL,
          PRIMARY KEY (productId, reviewId)
        )
      ''');

      final now = DateTime.now().millisecondsSinceEpoch;

      // Get a batch (may be null if database isn't ready)
      final batch = await _offlineStorageService.batch();
      if (batch == null) return;

      for (final review in reviews) {
        // Insert or replace the review in database
        batch.insert('reviews', {
          'id': review.id,
          'userId': review.userId,
          'userName': review.userName,
          'productId': review.productId,
          'rating': review.rating,
          'title': review.title,
          'comment': review.comment,
          'userImage':
              review.userImage ??
              '', // Handle null userImage by providing a default empty string
          'createdAt': review.createdAt.toIso8601String(),
          'updatedAt': review.updatedAt.toIso8601String(),
          'helpfulCount': review.helpfulCount,
          'isHelpful': review.isHelpful ? 1 : 0,
          'isVerifiedPurchase': review.isVerifiedPurchase ? 1 : 0,
          'data': jsonEncode(review.toJson()),
          'lastUpdated': now,
        }, conflictAlgorithm: ConflictAlgorithm.replace);

        // Add this review to the product_reviews mapping table
        batch.insert('product_reviews', {
          'productId': review.productId,
          'reviewId': review.id,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }

      await batch.commit(noResult: true);
    } catch (e) {
      logger.e('Error saving reviews offline: $e');
    }
  }

  Future<List<Review>> _getOfflineReviews(String productId) async {
    try {
      // Query reviews for this product using the mapping table
      final List<Map<String, dynamic>> reviewIds = await _offlineStorageService
          .query(
            'product_reviews',
            columns: ['reviewId'],
            where: 'productId = ?',
            whereArgs: [productId],
          );

      if (reviewIds.isEmpty) return [];

      // Get all review IDs for this product
      final List<String> ids =
          reviewIds.map((row) => row['reviewId'] as String).toList();

      // Get the actual reviews
      final reviews = <Review>[];

      for (final id in ids) {
        final List<Map<String, dynamic>> results = await _offlineStorageService
            .query('reviews', where: 'id = ?', whereArgs: [id]);

        if (results.isNotEmpty) {
          final reviewData =
              jsonDecode(results.first['data'] as String)
                  as Map<String, dynamic>;
          reviews.add(Review.fromJson(reviewData));
        }
      }

      return reviews;
    } catch (e) {
      logger.e('Error retrieving offline reviews: $e');
      return [];
    }
  }

  Future<void> _saveReviewStatsOffline(
    String productId,
    Map<String, dynamic> stats,
  ) async {
    try {
      // Create review_stats table if it doesn't exist
      await _offlineStorageService.executeQuery('''
        CREATE TABLE IF NOT EXISTS review_stats(
          productId TEXT PRIMARY KEY,
          averageRating REAL NOT NULL,
          totalReviews INTEGER NOT NULL,
          ratingCounts TEXT NOT NULL,
          lastUpdated INTEGER NOT NULL
        )
      ''');

      // Save review stats
      await _offlineStorageService.insert('review_stats', {
        'productId': productId,
        'averageRating': stats['averageRating'] ?? 0.0,
        'totalReviews': stats['totalReviews'] ?? 0,
        'ratingCounts': jsonEncode(stats['ratingCounts'] ?? {}),
        'lastUpdated': DateTime.now().millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (e) {
      logger.e('Error saving review stats offline: $e');
    }
  }

  Future<Map<String, dynamic>> _getOfflineReviewStats(String productId) async {
    try {
      // Make sure the table exists
      await _offlineStorageService.executeQuery('''
        CREATE TABLE IF NOT EXISTS review_stats(
          productId TEXT PRIMARY KEY,
          averageRating REAL NOT NULL,
          totalReviews INTEGER NOT NULL,
          ratingCounts TEXT NOT NULL,
          lastUpdated INTEGER NOT NULL
        )
      ''');

      final List<Map<String, dynamic>> results = await _offlineStorageService
          .query(
            'review_stats',
            where: 'productId = ?',
            whereArgs: [productId],
          );

      if (results.isEmpty) {
        return _getDefaultStats();
      }

      final row = results.first;
      final Map<String, dynamic> ratingCounts =
          jsonDecode(row['ratingCounts'] as String) as Map<String, dynamic>;

      return {
        'averageRating': row['averageRating'] as double,
        'totalReviews': row['totalReviews'] as int,
        'ratingCounts': ratingCounts,
      };
    } catch (e) {
      logger.e('Error retrieving offline review stats: $e');
      return _getDefaultStats();
    }
  }

  Map<String, dynamic> _getDefaultStats() {
    return {
      'averageRating': 0.0,
      'totalReviews': 0,
      'ratingCounts': {'5': 0, '4': 0, '3': 0, '2': 0, '1': 0},
    };
  }

  /// Check if the user has purchased the product
  Future<bool> hasUserPurchasedProduct(String productId, String token) async {
    try {
      final response = await _client.get(
        Uri.parse('${ApiConfig.apiUrl}/users/purchases/verify/$productId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        return data['hasPurchased'] ?? false;
      }
      return false;
    } catch (e) {
      logger.e('Error verifying purchase: $e');
      return false;
    }
  }

  /// Get reviews sorted by options
  Future<List<Review>> getProductReviewsSorted(
    String productId, {
    String sortBy = 'newest', // 'newest', 'highest', 'lowest', 'helpful'
    bool verifiedOnly = false,
    int? starFilter,
    int page = 1,
    int limit = 10,
  }) async {
    try {
      // Check if we're online
      bool isOnline = await _offlineStorageService.isOnline();

      if (isOnline) {
        final queryParams = {
          'page': page.toString(),
          'limit': limit.toString(),
          'sort': sortBy,
          if (verifiedOnly) 'verifiedOnly': 'true',
          if (starFilter != null) 'rating': starFilter.toString(),
        };

        final uri = Uri.parse(
          '${ApiConfig.apiUrl}/products/$productId/reviews',
        ).replace(queryParameters: queryParams);

        try {
          final response = await _client.get(
            uri,
            headers: {'Content-Type': 'application/json'},
          );

          if (response.statusCode == 200) {
            final Map<String, dynamic> data = jsonDecode(response.body);

            // Add a null check for the reviews field
            if (data.containsKey('reviews') && data['reviews'] != null) {
              final List<dynamic> reviewsJson =
                  data['reviews'] as List<dynamic>;

              // Process each review carefully
              final List<Review> reviews = [];
              for (var json in reviewsJson) {
                try {
                  reviews.add(Review.fromJson(json));
                } catch (e) {
                  logger.w('Error parsing review: $e');
                  // Skip this review and continue with others
                }
              }

              // Save reviews to offline storage if any were parsed successfully
              if (reviews.isNotEmpty) {
                await _saveReviewsOffline(reviews);
              }

              return reviews;
            } else {
              logger.w('No reviews found in the response');
              // Return empty list if no reviews were found in the response
              return [];
            }
          } else {
            logger.w('API request failed: ${response.statusCode}');
            // If API request fails, try to get data from offline storage and sort manually
            final reviews = await _getOfflineReviews(productId);
            return _sortOfflineReviews(
              reviews,
              sortBy,
              verifiedOnly,
              starFilter,
            );
          }
        } catch (e) {
          logger.e('Error in HTTP request: $e');
          // If HTTP request fails, try to get data from offline storage
          final reviews = await _getOfflineReviews(productId);
          return _sortOfflineReviews(reviews, sortBy, verifiedOnly, starFilter);
        }
      } else {
        // If offline, get data from local storage and sort manually
        final reviews = await _getOfflineReviews(productId);
        return _sortOfflineReviews(reviews, sortBy, verifiedOnly, starFilter);
      }
    } catch (e) {
      logger.e('Error fetching sorted product reviews: $e');
      // Try to get from offline storage as fallback
      final reviews = await _getOfflineReviews(productId);
      return _sortOfflineReviews(reviews, sortBy, verifiedOnly, starFilter);
    }
  }

  /// Sort offline reviews based on the provided criteria
  List<Review> _sortOfflineReviews(
    List<Review> reviews,
    String sortBy,
    bool verifiedOnly,
    int? starFilter,
  ) {
    // Filter by verification status if requested
    if (verifiedOnly) {
      reviews = reviews.where((review) => review.isVerifiedPurchase).toList();
    }

    // Filter by star rating if requested
    if (starFilter != null) {
      reviews = reviews.where((review) => review.rating == starFilter).toList();
    }

    // Sort the reviews
    switch (sortBy) {
      case 'newest':
        reviews.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case 'highest':
        reviews.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case 'lowest':
        reviews.sort((a, b) => a.rating.compareTo(b.rating));
        break;
      case 'helpful':
        reviews.sort((a, b) => b.helpfulCount.compareTo(a.helpfulCount));
        break;
    }

    return reviews;
  }
}
