import 'package:intl/intl.dart';
import 'package:logging/logging.dart';

// Logger for this file
final _logger = Logger('OrderModel');

class OrderModel {
  final String id;
  final List<OrderItem> orderItems;
  final String paymentMethod;
  final PaymentResult? paymentResult;
  final double taxPrice;
  final double totalPrice;
  final String currency;
  final bool isPaid;
  final DateTime? paidAt;
  final bool isDelivered;
  final DateTime? deliveredAt;
  final DateTime createdAt;
  final String status;
  final String? trackingNumber;
  final Map<String, dynamic>? shippingAddress;

  OrderModel({
    required this.id,
    required this.orderItems,
    required this.paymentMethod,
    this.paymentResult,
    required this.taxPrice,
    required this.totalPrice,
    this.currency = 'ETB',
    required this.isPaid,
    this.paidAt,
    required this.isDelivered,
    this.deliveredAt,
    required this.createdAt,
    required this.status,
    this.trackingNumber,
    this.shippingAddress,
  });

  // Getters for derived properties
  String get statusText {
    switch (status.toLowerCase()) {
      case 'processing': return 'Processing';
      case 'shipped': return 'Legacy order';
      case 'delivered': return 'Completed';
      case 'cancelled': return 'Cancelled';
      case 'pending': return 'Pending';
      default: return status.isEmpty ? 'Pending' : status[0].toUpperCase() + status.substring(1);
    }
  }

  bool get isInProgress => const {'processing', 'shipped'}.contains(status.toLowerCase());

  double get deliveryFee => _parseDouble(shippingAddress?['delivery_fee'], 0.0);

  String get formattedDate => DateFormat('MMM d, yyyy').format(createdAt);

  // Note: Use PriceDisplay widget for currency conversion instead of this getter
  String get formattedTotal => totalPrice.toStringAsFixed(2);

  // Returns true if the order has tracking information
  bool get isShipped =>
      status.toLowerCase() == 'shipped' || trackingNumber != null;

  // Returns a user-friendly order ID (first 8 chars)
  String get shortId =>
      id.length > 8 ? id.substring(0, 8).toUpperCase() : id.toUpperCase();

  // Check if order has been completed (either delivered or cancelled)
  bool get isCompleted => const {'delivered', 'cancelled'}.contains(status.toLowerCase());

  // Factory constructor to create an OrderModel from JSON
  factory OrderModel.fromJson(Map<String, dynamic> json) {
    try {
      // Convert orderItems from JSON
      List<OrderItem> items = [];
      final rawItems = json['orderItems'] ?? json['order_items'];
      if (rawItems != null && rawItems is List) {
        items =
            rawItems.map((itemJson) => OrderItem.fromJson(itemJson)).toList();
      }

      // Parse dates - handle various formats safely
      DateTime? paidAt;
      final rawPaidAt = json['paidAt'] ?? json['paid_at'];
      if (rawPaidAt != null) {
        try {
          paidAt = DateTime.parse(rawPaidAt.toString());
        } catch (e) {
          // Fallback for alternative date formats
          paidAt = null;
        }
      }

      DateTime? deliveredAt;
      final rawDeliveredAt = json['deliveredAt'] ?? json['delivered_at'];
      if (rawDeliveredAt != null) {
        try {
          deliveredAt = DateTime.parse(rawDeliveredAt.toString());
        } catch (e) {
          // Fallback for alternative date formats
          deliveredAt = null;
        }
      }

      DateTime createdAt;
      final rawCreatedAt = json['createdAt'] ?? json['created_at'];
      if (rawCreatedAt != null) {
        try {
          createdAt = DateTime.parse(rawCreatedAt.toString());
        } catch (e) {
          // Fallback for missing or invalid date
          createdAt = DateTime.now();
        }
      } else {
        createdAt = DateTime.now();
      }

      final rawShippingAddress = json['shippingAddress'] ?? json['shipping_address'];
      final Map<String, dynamic>? shippingAddress = rawShippingAddress is Map
          ? Map<String, dynamic>.from(rawShippingAddress)
          : null;

      // Parse the status from JSON or derive it from other properties
      String status = 'pending';
      if (json['status'] != null && json['status'].toString().isNotEmpty) {
        status = json['status'].toString().toLowerCase();
      } else {
        // Derive status if not explicitly provided
        if ((json['isDelivered'] ?? json['is_delivered']) == true) {
          status = 'delivered';
        } else if ((json['isPaid'] ?? json['is_paid']) == true) {
          status = 'processing';
        }
      }

      return OrderModel(
        id: json['id']?.toString() ?? '',
        orderItems: items,
        paymentMethod:
            json['paymentMethod'] ?? json['payment_method'] ?? 'Not specified',
        paymentResult:
            (json['paymentResult'] ?? json['payment_result']) != null
                ? PaymentResult.fromJson(
                  json['paymentResult'] ?? json['payment_result'],
                )
                : null,
        taxPrice: _parseDouble(json['taxPrice'] ?? json['tax_price'], 0.0),
        totalPrice: _parseDouble(
          json['totalPrice'] ?? json['total_price'],
          0.0,
        ),
        currency: (json['currency'] ?? 'ETB').toString().toUpperCase(),
        isPaid: json['isPaid'] ?? json['is_paid'] ?? false,
        paidAt: paidAt,
        isDelivered: json['isDelivered'] ?? json['is_delivered'] ?? false,
        deliveredAt: deliveredAt,
        createdAt: createdAt,
        status: status,
        trackingNumber:
            (json['trackingNumber'] ?? json['tracking_number'])?.toString(),
        shippingAddress: shippingAddress,
      );
    } catch (e) {
      // Log the error for debugging but return a valid object
      _logger.warning('Error parsing OrderModel: $e');
      // Return a minimal valid object
      return OrderModel(
        id: json['id']?.toString() ?? '',
        orderItems: [],
        paymentMethod: 'Not specified',
        taxPrice: 0.0,
        totalPrice: 0.0,
        isPaid: false,
        isDelivered: false,
        createdAt: DateTime.now(),
        status: 'error',
      );
    }
  }

  // Helper method to safely parse doubles
  static double _parseDouble(dynamic value, double defaultValue) {
    if (value == null) return defaultValue;

    if (value is double) return value;
    if (value is int) return value.toDouble();

    try {
      return double.tryParse(value.toString()) ?? defaultValue;
    } catch (e) {
      return defaultValue;
    }
  }

  // Method to convert OrderModel to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'orderItems': orderItems.map((item) => item.toJson()).toList(),
      'paymentMethod': paymentMethod,
      'paymentResult': paymentResult?.toJson(),
      'taxPrice': taxPrice,
      'totalPrice': totalPrice,
      'currency': currency,
      'isPaid': isPaid,
      'paidAt': paidAt?.toIso8601String(),
      'isDelivered': isDelivered,
      'deliveredAt': deliveredAt?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'status': status,
      'trackingNumber': trackingNumber,
      'shipping_address': shippingAddress,
    };
  }

  // Create a copy of this OrderModel with optional field updates
  OrderModel copyWith({
    String? id,
    List<OrderItem>? orderItems,
    String? paymentMethod,
    PaymentResult? paymentResult,
    double? taxPrice,
    double? totalPrice,
    String? currency,
    bool? isPaid,
    DateTime? paidAt,
    bool? isDelivered,
    DateTime? deliveredAt,
    DateTime? createdAt,
    String? status,
    String? trackingNumber,
    Map<String, dynamic>? shippingAddress,
  }) {
    return OrderModel(
      id: id ?? this.id,
      orderItems: orderItems ?? this.orderItems,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentResult: paymentResult ?? this.paymentResult,
      taxPrice: taxPrice ?? this.taxPrice,
      totalPrice: totalPrice ?? this.totalPrice,
      currency: currency ?? this.currency,
      isPaid: isPaid ?? this.isPaid,
      paidAt: paidAt ?? this.paidAt,
      isDelivered: isDelivered ?? this.isDelivered,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      trackingNumber: trackingNumber ?? this.trackingNumber,
      shippingAddress: shippingAddress ?? this.shippingAddress,
    );
  }
}

class OrderItem {
  final String id;
  final String name;
  final int qty;
  final String image;
  final double price;
  final String? product;

  OrderItem({
    required this.id,
    required this.name,
    required this.qty,
    required this.image,
    required this.price,
    this.product,
  });

  // Calculate total price for this item
  double get total => price * qty;

  // Factory constructor to create an OrderItem from JSON
  factory OrderItem.fromJson(Map<String, dynamic> json) {
    try {
      return OrderItem(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? 'Unknown Item',
        qty: int.tryParse(json['qty']?.toString() ?? '') ?? 1,
        image: json['image']?.toString() ?? '',
        price: OrderModel._parseDouble(json['price'], 0.0),
        product: json['product']?.toString(),
      );
    } catch (e) {
      // Log error but return a valid object
      _logger.warning('Error parsing OrderItem: $e');
      return OrderItem(
        id: '',
        name: 'Error Item',
        qty: 1,
        image: '',
        price: 0.0,
      );
    }
  }

  // Method to convert OrderItem to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'qty': qty,
      'image': image,
      'price': price,
      'product': product,
    };
  }

  // Create a copy of this OrderItem with optional field updates
  OrderItem copyWith({
    String? id,
    String? name,
    int? qty,
    String? image,
    double? price,
    String? product,
  }) {
    return OrderItem(
      id: id ?? this.id,
      name: name ?? this.name,
      qty: qty ?? this.qty,
      image: image ?? this.image,
      price: price ?? this.price,
      product: product ?? this.product,
    );
  }
}

class PaymentResult {
  final String id;
  final String status;
  final String updateTime;
  final String? emailAddress;

  PaymentResult({
    required this.id,
    required this.status,
    required this.updateTime,
    this.emailAddress,
  });

  // Factory constructor to create a PaymentResult from JSON
  factory PaymentResult.fromJson(Map<String, dynamic> json) {
    return PaymentResult(
      id: json['id']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      updateTime: json['update_time']?.toString() ?? '',
      emailAddress: json['email_address']?.toString(),
    );
  }

  // Method to convert PaymentResult to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'status': status,
      'update_time': updateTime,
      'email_address': emailAddress,
    };
  }

  // Create a copy of this PaymentResult with optional field updates
  PaymentResult copyWith({
    String? id,
    String? status,
    String? updateTime,
    String? emailAddress,
  }) {
    return PaymentResult(
      id: id ?? this.id,
      status: status ?? this.status,
      updateTime: updateTime ?? this.updateTime,
      emailAddress: emailAddress ?? this.emailAddress,
    );
  }
}

// State class for the OrderProvider
class OrderState {
  final List<OrderModel> orders;
  final OrderModel? currentOrder;
  final bool isLoading;
  final String? error;

  OrderState({
    this.orders = const [],
    this.currentOrder,
    this.isLoading = false,
    this.error,
  });

  OrderState copyWith({
    List<OrderModel>? orders,
    OrderModel? currentOrder,
    bool? isLoading,
    String? error,
  }) {
    return OrderState(
      orders: orders ?? this.orders,
      currentOrder: currentOrder ?? this.currentOrder,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }

  // Clear the error state
  OrderState clearError() {
    return OrderState(
      orders: orders,
      currentOrder: currentOrder,
      isLoading: isLoading,
      error: null,
    );
  }
}
