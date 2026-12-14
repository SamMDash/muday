import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/orders/data/models/order_fulfillment_model.dart';
import 'package:zemen/features/sellers/services/seller_fulfillment_service.dart';

final sellerFulfillmentServiceProvider = Provider<SellerFulfillmentService>((ref) {
  return SellerFulfillmentService();
});

/// Real order & fulfillment metrics for seller dashboard
final sellerFulfillmentSummaryProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final service = ref.watch(sellerFulfillmentServiceProvider);
  return service.getFulfillmentSummary();
});

/// Current filter selection on the seller orders screen
final sellerFulfillmentFilterProvider = StateProvider<String>((ref) => 'all');

/// List of fulfillments for the seller matching the active filter
final sellerFulfillmentsProvider = FutureProvider<List<OrderFulfillmentModel>>((ref) async {
  final service = ref.watch(sellerFulfillmentServiceProvider);
  final filter = ref.watch(sellerFulfillmentFilterProvider);
  return service.getSellerFulfillments(status: filter);
});

/// Single order fulfillment packages provider for buyer tracking
final orderFulfillmentsProvider = FutureProvider.family<List<OrderFulfillmentModel>, String>((ref, orderId) async {
  final service = ref.watch(sellerFulfillmentServiceProvider);
  return service.getSellerFulfillments(orderId: orderId);
});
