import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:zemen/models/review.dart';
import 'package:zemen/services/database/offline_storage_service.dart';
import 'package:logger/logger.dart';
import 'package:zemen/constants/config.dart';

final logger = Logger();

/// Service for managing product reviews
class ReviewService {
  /// Base API URL
  final String _baseUrl;
  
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
      offlineStorageService: offlineStorageService ?? await OfflineStorageService.getInstance(),
    );
    return service;
  }

  /// Private internal constructor
  ReviewService._internal({
    required String? baseUrl,
    required http.Client? client,
    required OfflineStorageService offlineStorageService,
  })  : _baseUrl = baseUrl ?? ApiConfig.baseUrl,
        _client = client ?? http.Client(),
        _offlineStorageService = offlineStorageService;
  
  /// Get reviews for a specific product
  Future<List<Review>> getProductReviews(String productId, {int page = 1, int limit = 10}) async {
    try {
      // Check if we're online
      bool isOnline = await _offlineStorageService.isOnline();
      
      if (isOnline) {
        final response = await _client.get(
          Uri.parse('$_baseUrl/products/$productId/reviews?page=$page&limit=$limit'),
          headers: {'Content-Type': 'application/json'},
        );
        
        if (response.statusCode == 200) {
          final Map<String, dynamic> data = jsonDecode(response.body);
          final List<dynamic> reviewsJson = data['reviews'];
          final List<Review> reviews = reviewsJson.map((json) => Review.fromJson(json)).toList();
          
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
          Uri.parse('$_baseUrl/products/$productId/reviews/stats'),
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
          Uri.parse('$_baseUrl/reviews'),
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
          throw Exception('Failed to submit review: ${response.statusCode}');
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
          Uri.parse('$_baseUrl/reviews/$reviewId'),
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
  Future<void> markReviewHelpful(String reviewId, bool isHelpful, String token) async {
    try {
      final response = await _client.post(
        Uri.parse('$_baseUrl/reviews/$reviewId/helpful'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'isHelpful': isHelpful}),
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to mark review as helpful: ${response.statusCode}');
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
        Uri.parse('$_baseUrl/reviews/$reviewId'),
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
  
  // Define missing methods for offline storage operations
  Future<void> _saveReviewsOffline(List<Review> reviews) async {
    // Implementation for saving reviews offline
  }

  Future<List<Review>> _getOfflineReviews(String productId) async {
    // Implementation for retrieving offline reviews
    return [];
  }

  Future<void> _saveReviewStatsOffline(String productId, Map<String, dynamic> stats) async {
    // Implementation for saving review stats offline
  }

  Future<Map<String, dynamic>> _getOfflineReviewStats(String productId) async {
    // Implementation for retrieving offline review stats
    return {};
  }
}