import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/features/products/data/models/review.dart';
import 'package:zemen/core/services/database/offline_storage_service.dart';
import 'package:zemen/core/utils/app_logger.dart';

final logger = AppLogger.getModuleLogger('ReviewService');

/// Service for managing product reviews using Supabase
class ReviewService {
  final SupabaseClient _client;

  ReviewService({
    SupabaseClient? client,
    required OfflineStorageService offlineStorageService,
  }) : _client = client ?? Supabase.instance.client;

  static Future<ReviewService> create({
    SupabaseClient? client,
    OfflineStorageService? offlineStorageService,
  }) async {
    return ReviewService(
      client: client,
      offlineStorageService: offlineStorageService ?? await OfflineStorageService.getInstance(),
    );
  }

  /// Get reviews for a specific product
  Future<List<Review>> getProductReviews(
    String productId, {
    int page = 1,
    int limit = 10,
  }) async {
    try {
      final from = (page - 1) * limit;
      final to = from + limit - 1;

      final response = await _client
          .from('reviews')
          .select()
          .eq('product_id', productId)
          .order('created_at', ascending: false)
          .range(from, to);

      final List<dynamic> data = response;
      final reviews = data.map((json) => Review.fromJson(json)).toList();

      return reviews;
    } catch (e) {
      logger.e('Error fetching product reviews from Supabase: $e');
      rethrow;
    }
  }

  /// Submit a new review
  Future<Review> submitReview({
    required String productId,
    required String title,
    required String comment,
    required double rating,
  }) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw Exception('Not authenticated');

      final reviewData = {
        'product_id': productId,
        'user_id': user.id,
        'user_name': user.userMetadata?['name'] ?? user.email ?? 'Anonymous',
        'title': title,
        'comment': comment,
        'rating': rating.toInt(),
      };

      final response = await _client.from('reviews').insert(reviewData).select().single();
      return Review.fromJson(response);
    } catch (e) {
      logger.e('Error submitting review to Supabase: $e');
      rethrow;
    }
  }

  /// Get review stats
  Future<Map<String, dynamic>> getReviewStats(String productId) async {
    try {
      final response = await _client.rpc('get_product_review_stats', params: {
        'prod_id': productId,
      });
      return Map<String, dynamic>.from(response);
    } catch (e) {
      logger.e('Error getting review stats from Supabase: $e');
      // Fallback: manual calculation or return empty
      return {'rating': 0.0, 'numReviews': 0};
    }
  }

  Future<void> markReviewHelpful(String reviewId) async {
    // Implementation for marking review as helpful
    // Could update a 'helpful_marked_by' JSONB column or a separate table
    final user = _client.auth.currentUser;
    if (user == null) return;
    
    // Simplified: increment helpful count
    await _client.rpc('increment_review_helpful_count', params: {'r_id': reviewId});
  }

  Future<void> deleteReview(String reviewId) async {
    await _client.from('reviews').delete().eq('id', reviewId);
  }

  Future<void> replyToReview(String reviewId, String reply) async {
    // Implementation for replying to a review (seller/admin only)
    await _client.from('reviews').update({'seller_reply': reply}).eq('id', reviewId);
  }

  Future<void> reportReview(String reviewId, String reason) async {
    // Implementation for reporting a review
    await _client.from('notifications').insert({
      'title': 'Review Reported',
      'body': 'Review $reviewId reported for: $reason',
      'type': 'system',
    });
  }

  Future<void> editReview({
    required String reviewId,
    required String title,
    required String comment,
    required double rating,
    String? token, // Keep for compatibility
  }) async {
    await _client.from('reviews').update({
      'title': title,
      'comment': comment,
      'rating': rating.toInt(),
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', reviewId);
  }
}
