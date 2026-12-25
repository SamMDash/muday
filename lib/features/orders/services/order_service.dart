import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/features/orders/services/order_idempotency.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/features/orders/data/models/order_model.dart';
import 'package:zemen/features/profile/data/models/address_model.dart';
import 'package:zemen/features/profile/services/address_service.dart';
import 'package:zemen/features/orders/data/models/order_fulfillment_model.dart';
import 'package:zemen/core/error/api_exception.dart';
import 'package:zemen/core/utils/app_logger.dart';
import 'package:uuid/uuid.dart';

final logger = AppLogger.getModuleLogger('OrderService');

class OrderService {
  final SupabaseClient _client;

  OrderService({SupabaseClient? client}) : _client = client ?? Supabase.instance.client;

  // Keep track of order status update streams
  final Map<String, StreamController<OrderModel>> _orderStreamControllers = {};
  final Map<String, Future<String>> _pendingIdempotencyKeyLoads = {};

  Future<String> _getPendingIdempotencyKey(String fingerprint) async {
    final pending = _pendingIdempotencyKeyLoads[fingerprint];
    if (pending != null) return pending;

    final load = () async {
      final prefs = await SharedPreferences.getInstance();
      final preferenceKey = 'pending_order_idempotency_$fingerprint';
      final stored = prefs.getString(preferenceKey);
      if (stored != null &&
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
            caseSensitive: false,
          ).hasMatch(stored)) {
        return stored;
      }
      final generated = const Uuid().v4();
      await prefs.setString(preferenceKey, generated);
      return generated;
    }();

    _pendingIdempotencyKeyLoads[fingerprint] = load;
    try {
      return await load;
    } finally {
      _pendingIdempotencyKeyLoads.remove(fingerprint);
    }
  }

  /// Returns the signed-in buyer's saved addresses. A matching local
  /// snapshot is returned immediately while Supabase refreshes it silently.
  /// Order creation explicitly bypasses this cache and validates server state.
  Future<List<Map<String, dynamic>>> getShippingAddresses({
    bool useCache = true,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null || _client.auth.currentSession == null) {
      throw ApiException('Not authenticated');
    }
    final userId = user.id;
    final addressService = AddressService(client: _client);

    Map<String, dynamic> toShippingAddress(AddressModel address) => {
      'id': address.id,
      'full_name': address.fullName,
      'phone_number': address.phoneNumber,
      'address_line1': address.addressLine1,
      'address_line2': address.addressLine2,
      'city': address.city,
      'state': address.state,
      'postal_code': address.postalCode,
      'country': address.country,
      'is_default': address.isDefault,
    };

    try {
      if (useCache) {
        final cached = await addressService.getCachedAddresses();
        if (_client.auth.currentUser?.id != userId ||
            _client.auth.currentSession == null) {
          return const [];
        }
        if (cached.isNotEmpty) {
          unawaited(addressService.getAddresses().catchError((_) => const <AddressModel>[]));
          return cached.map(toShippingAddress).toList(growable: false);
        }
      }

      final addresses = await addressService.getAddresses();
      if (_client.auth.currentUser?.id != userId ||
          _client.auth.currentSession == null) {
        return const [];
      }
      return addresses.map(toShippingAddress).toList(growable: false);
    } catch (e) {
      logger.e('Error fetching delivery addresses: $e');
      if (e is ApiException) rethrow;
      throw ApiException('Could not load your saved delivery addresses.');
    }
  }

  /// Returns the user's default address (or most recently saved address).
  Future<Map<String, dynamic>?> getDefaultShippingAddress({
    bool useCache = true,
  }) async {
    final addresses = await getShippingAddresses(useCache: useCache);
    if (addresses.isEmpty) return null;
    return addresses.first;
  }

  Future<Map<String, dynamic>?> _getOwnedShippingAddress(
    String addressId,
    String userId,
  ) async {
    try {
      final response = await _client
          .from('addresses')
          .select('full_name, phone_number, address_line1, address_line2, city, state, postal_code, country')
          .eq('id', addressId)
          .eq('user_id', userId)
          .maybeSingle();
      return response == null ? null : Map<String, dynamic>.from(response);
    } catch (e) {
      logger.e('Error resolving selected delivery address: $e');
      throw ApiException('Could not verify the selected delivery address.');
    }
  }

  // Create a new order through the database's authoritative pricing and inventory transaction.
  Future<OrderModel> createOrder({
    required List<Map<String, dynamic>> orderItems,
    required String paymentMethod,
    String? shippingAddressId,
  }) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw ApiException('Not authenticated');
      if (paymentMethod != 'direct') {
        throw ApiException('Online product payments are not enabled. Choose direct seller settlement.');
      }

      final address = shippingAddressId == null
          ? await getDefaultShippingAddress(useCache: false)
          : await _getOwnedShippingAddress(shippingAddressId, user.id);
      if (address == null) {
        throw ApiException('Choose a saved delivery address before placing your order.');
      }

      final quantitiesByProduct = <String, int>{};
      final productIdPattern = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
        caseSensitive: false,
      );
      for (final item in orderItems) {
        final productId =
            (item['id'] ?? item['product_id'] ?? item['product'] ?? '')
                .toString()
                .trim();
        final quantity =
            int.tryParse((item['qty'] ?? item['quantity'] ?? '').toString()) ??
                0;
        if (!productIdPattern.hasMatch(productId) ||
            quantity < 1 ||
            quantity > 99) {
          throw ApiException(
            'Your cart contains an invalid product or quantity.',
          );
        }
        final combined = (quantitiesByProduct[productId] ?? 0) + quantity;
        if (combined > 99) {
          throw ApiException(
            'A product cannot be ordered in a combined quantity greater than 99.',
          );
        }
        quantitiesByProduct[productId] = combined;
      }
      final lines = quantitiesByProduct.entries
          .map((entry) => <String, dynamic>{
                'id': entry.key,
                'quantity': entry.value,
              })
          .toList()
        ..sort((a, b) => a['id'].toString().compareTo(b['id'].toString()));

      if (lines.isEmpty || lines.length > 50) {
        throw ApiException(
          'Your cart is empty or contains too many product lines.',
        );
      }

      final cityAndRegion = '${address['city'] ?? ''} ${address['state'] ?? ''}'.toLowerCase();
      final deliveryZone = cityAndRegion.contains('addis') ? 'addis' : 'regional';
      final shippingAddress = <String, dynamic>{
        'full_name': address['full_name'],
        'phone_number': address['phone_number'],
        'address_line1': address['address_line1'],
        'address_line2': address['address_line2'],
        'city': address['city'],
        'state': address['state'],
        'postal_code': address['postal_code'],
        'country': address['country'] ?? 'Ethiopia',
        'delivery_zone': deliveryZone,
      };

      final fingerprint = orderRequestFingerprint(
        userId: user.id,
        lines: lines,
        shippingAddress: shippingAddress,
        deliveryZone: deliveryZone,
        paymentMethod: 'direct',
      );
      final idempotencyKey = await _getPendingIdempotencyKey(fingerprint);

      final response = await _client.rpc(
        'create_order_with_inventory',
        params: {
          'p_lines': lines,
          'p_shipping_address': shippingAddress,
          'p_delivery_zone': deliveryZone,
          'p_payment_method': 'direct',
          'p_idempotency_key': idempotencyKey,
        },
      );

      if (response is! Map) {
        throw ApiException('The order service returned an invalid response. Please try again.');
      }
      final orderId = response['order_id']?.toString();
      if (orderId == null || orderId.isEmpty) {
        throw ApiException('The order could not be confirmed. Please check your orders.');
      }

      final order = await getOrderById(orderId);
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('pending_order_idempotency_$fingerprint');
      _startOrderTracking(order.id);
      return order;
    } on ApiException {
      rethrow;
    } on PostgrestException catch (e) {
      logger.e('Secure order creation failed: ${e.message}');
      throw ApiException(_orderCreationError(e.message));
    } catch (e) {
      logger.e('Error creating order in Supabase: $e');
      throw ApiException('Failed to create order. Please try again.');
    }
  }

  String _orderCreationError(String message) {
    if (message.contains('OUT_OF_STOCK')) return 'One or more products do not have enough stock.';
    if (message.contains('PRODUCT_UNAVAILABLE')) return 'One or more products are no longer available.';
    if (message.contains('ADDRESS_REQUIRED')) return 'Add a default delivery address before placing an order.';
    if (message.contains('MEMBERSHIP_REQUIRED')) return 'An active buyer membership is required to place orders.';
    if (message.contains('MIXED_CURRENCIES')) return 'Place separate orders for products priced in different currencies.';
    if (message.contains('SELF_PURCHASE_NOT_ALLOWED')) return 'You cannot order a product sold by your own account.';
    if (message.contains('INTERNATIONAL_SHIPPING_UNAVAILABLE')) return 'Checkout currently supports delivery addresses in Ethiopia only.';
    if (message.contains('PAYMENT_METHOD_DISABLED')) return 'Online product payments are not enabled yet.';
    return 'We could not place the order. Review your delivery address and cart, then try again.';
  }

  // Get order by ID
  Future<OrderModel> getOrderById(String orderId) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw ApiException('Not authenticated');
      final response = await _client
          .from('orders')
          .select()
          .eq('id', orderId)
          .eq('user_id', user.id)
          .single();
      return OrderModel.fromJson(response);
    } on ApiException {
      rethrow;
    } catch (e) {
      logger.e('Error fetching buyer order from Supabase: $e');
      throw ApiException('This order could not be found or is not available to your account.');
    }
  }

  // Payment state is intentionally not mutable from the client.
  // Only the server-side fulfill_order RPC may mark an order as paid.

  // Get current user's orders
  Future<List<OrderModel>> getMyOrders() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw ApiException('Not authenticated');

      final response = await _client
          .from('orders')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false)
          .limit(200);

      final List<dynamic> data = response;
      return data.map((orderJson) => OrderModel.fromJson(orderJson)).toList();
    } catch (e) {
      logger.e('Error fetching user orders from Supabase: $e');
      throw ApiException('Failed to fetch orders');
    }
  }

  // Real-time order tracking
  Stream<OrderModel> trackOrder(String orderId) {
    if (_orderStreamControllers.containsKey(orderId)) {
      return _orderStreamControllers[orderId]!.stream;
    }

    final controller = StreamController<OrderModel>.broadcast();
    _orderStreamControllers[orderId] = controller;

    // Initial fetch
    getOrderById(orderId).then((order) {
      if (!controller.isClosed) {
        controller.add(order);
      }
    }).catchError((e) {
      if (!controller.isClosed) {
        controller.addError(e);
      }
    });

    // Subscribe to changes
    final subscription = _client
        .from('orders')
        .stream(primaryKey: ['id'])
        .eq('id', orderId)
        .listen((data) {
          if (data.isNotEmpty && !controller.isClosed) {
            controller.add(OrderModel.fromJson(data.first));
          }
        });

    controller.onCancel = () {
      subscription.cancel();
      _orderStreamControllers.remove(orderId);
      controller.close();
    };

    return controller.stream;
  }

  void _startOrderTracking(String orderId) {
    trackOrder(orderId);
  }

  void _updateOrderStatus(OrderModel order) {
    if (_orderStreamControllers.containsKey(order.id)) {
      _orderStreamControllers[order.id]!.add(order);
    }
  }

  /// Get fulfillment packages for an order (buyer or seller)
  Future<List<OrderFulfillmentModel>> getOrderFulfillments(String orderId) async {
    try {
      final response = await _client
          .from('order_fulfillments')
          .select()
          .eq('order_id', orderId)
          .order('created_at', ascending: true);

      final List<dynamic> data = response;
      final rows = data.whereType<Map<String, dynamic>>().map((row) => Map<String, dynamic>.from(row)).toList();
      if (rows.isEmpty) return [];
      final ids = rows.map((row) => row['id'].toString()).toList();
      final settlementRows = await _client
          .from('direct_settlement_confirmations')
          .select('fulfillment_id, amount, currency, method, confirmed_at')
          .inFilter('fulfillment_id', ids);
      final settlements = <String, Map<String, dynamic>>{
        for (final row in settlementRows)
          row['fulfillment_id'].toString(): Map<String, dynamic>.from(row),
      };
      return rows.map((row) {
        final settlement = settlements[row['id']?.toString()];
        if (settlement != null) {
          row['direct_settlement_method'] = settlement['method'];
          row['direct_settlement_amount'] = settlement['amount'];
          row['direct_settlement_confirmed_at'] = settlement['confirmed_at'];
        }
        return OrderFulfillmentModel.fromJson(row);
      }).toList();
    } catch (e) {
      logger.e('Error fetching order fulfillments: $e');
      throw ApiException('Could not load shipment updates. Please try again.');
    }
  }

  /// Requests a return for a delivered product line. The database verifies
  /// order ownership, delivered status and remaining returnable quantity.
  Future<Map<String, dynamic>> requestReturn({
    required String fulfillmentId,
    required String productId,
    required int quantity,
    required String reason,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw ApiException('Not authenticated');
    if (quantity < 1 || quantity > 99 || reason.trim().isEmpty) {
      throw ApiException('Enter a valid return quantity and reason.');
    }
    try {
      final response = await _client.rpc('request_order_return', params: {
        'p_fulfillment_id': fulfillmentId,
        'p_items': [{'product_id': productId, 'quantity': quantity}],
        'p_reason': reason.trim(),
      });
      if (response is Map) return Map<String, dynamic>.from(response);
      throw ApiException('The return request could not be confirmed.');
    } on PostgrestException catch (e) {
      throw ApiException(e.message);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Could not submit the return request.');
    }
  }
}
