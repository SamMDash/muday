import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/core/error/api_exception.dart';
import 'package:zemen/core/utils/app_logger.dart';
import 'package:zemen/features/orders/data/models/order_fulfillment_model.dart';

final logger = AppLogger.getModuleLogger('SellerFulfillmentService');

class SellerFulfillmentService {
  final SupabaseClient _client;

  SellerFulfillmentService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  /// Fetches fulfillment packages belonging strictly to the authenticated seller
  Future<List<OrderFulfillmentModel>> getSellerFulfillments({
    String? status,
    String? orderId,
  }) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw ApiException('Not authenticated');

      var query = _client.from('seller_order_fulfillments_view').select();

      if (status != null && status.toLowerCase() != 'all') {
        query = query.eq('fulfillment_status', status.toLowerCase());
      }
      if (orderId != null && orderId.trim().isNotEmpty) {
        query = query.eq('order_id', orderId.trim());
      }

      final response = await query
          .order('created_at', ascending: false)
          .limit(500);
      final List<dynamic> data = response;
      return data
          .whereType<Map<String, dynamic>>()
          .map((json) => OrderFulfillmentModel.fromJson(json))
          .toList();
    } catch (e) {
      logger.e('Error fetching seller fulfillments: $e');
      throw ApiException('Failed to load seller fulfillments: $e');
    }
  }

  /// Fetches real order and fulfillment status counts for the authenticated seller
  Future<Map<String, dynamic>> getFulfillmentSummary() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw ApiException('Not authenticated');

      final response = await _client.rpc('get_seller_fulfillment_summary');
      if (response is Map) {
        return Map<String, dynamic>.from(response);
      }
      return {
        'total_orders': 0,
        'processing': 0,
        'shipped': 0,
        'delivered': 0,
        'cancelled': 0,
        'total_revenue': 0.0,
      };
    } catch (e) {
      logger.e('Error fetching fulfillment summary: $e');
      throw ApiException('Failed to load seller metrics: $e');
    }
  }

  /// Updates status and tracking information for a seller's fulfillment package
  Future<Map<String, dynamic>> updateFulfillmentStatus({
    required String fulfillmentId,
    required String status,
    String? trackingNumber,
    String? shippingCarrier,
    String? notes,
  }) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw ApiException('Not authenticated');

      final response = await _client.rpc('update_seller_fulfillment_status', params: {
        'p_fulfillment_id': fulfillmentId,
        'p_status': status.toLowerCase(),
        if (trackingNumber != null && trackingNumber.trim().isNotEmpty)
          'p_tracking_number': trackingNumber.trim(),
        if (shippingCarrier != null && shippingCarrier.trim().isNotEmpty)
          'p_shipping_carrier': shippingCarrier.trim(),
        if (notes != null && notes.trim().isNotEmpty)
          'p_notes': notes.trim(),
      });

      if (response is Map) {
        return Map<String, dynamic>.from(response);
      }
      return {'success': true};
    } catch (e) {
      logger.e('Error updating fulfillment status: $e');
      throw ApiException(e.toString().replaceAll('Exception: ', ''));
    }
  }
}
