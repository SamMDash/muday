import 'package:intl/intl.dart';

/// Represents a seller's fulfillment package within an order
class OrderFulfillmentModel {
  final String id;
  final String orderId;
  final String sellerId;
  final String status; // 'pending', 'processing', 'shipped', 'delivered', 'cancelled'
  final List<OrderFulfillmentItem> items;
  final double subtotal;
  final String? trackingNumber;
  final String? shippingCarrier;
  final String? fulfillmentNotes;
  final DateTime? shippedAt;
  final DateTime? deliveredAt;
  final DateTime? cancelledAt;
  final DateTime createdAt;
  final DateTime? orderCreatedAt;
  final String? orderStatus;
  final bool isPaid;
  final String currency;
  final String paymentMethod;
  final String? buyerName;
  final String? buyerDisplayName;
  final Map<String, dynamic>? shippingAddress;
  final String? directSettlementMethod;
  final double? directSettlementAmount;
  final DateTime? directSettlementConfirmedAt;

  const OrderFulfillmentModel({
    required this.id,
    required this.orderId,
    required this.sellerId,
    required this.status,
    required this.items,
    required this.subtotal,
    this.trackingNumber,
    this.shippingCarrier,
    this.fulfillmentNotes,
    this.shippedAt,
    this.deliveredAt,
    this.cancelledAt,
    required this.createdAt,
    this.orderCreatedAt,
    this.orderStatus,
    this.isPaid = false,
    this.currency = 'ETB',
    this.paymentMethod = 'unknown',
    this.buyerName,
    this.buyerDisplayName,
    this.shippingAddress,
    this.directSettlementMethod,
    this.directSettlementAmount,
    this.directSettlementConfirmedAt,
  });

  String get shortOrderId =>
      orderId.length > 8 ? orderId.substring(0, 8).toUpperCase() : orderId.toUpperCase();

  String get formattedCreatedAt => DateFormat('MMM d, yyyy h:mm a').format(createdAt);

  String get formattedShippedAt =>
      shippedAt != null ? DateFormat('MMM d, yyyy h:mm a').format(shippedAt!) : 'Not shipped yet';

  String get formattedDeliveredAt =>
      deliveredAt != null ? DateFormat('MMM d, yyyy h:mm a').format(deliveredAt!) : 'Not delivered yet';

  String get statusDisplay {
    switch (status.toLowerCase()) {
      case 'pending':
        if (paymentMethod == 'direct') return 'Awaiting Seller Acceptance';
        return isPaid ? 'Awaiting Processing' : 'Awaiting Payment';
      case 'processing':
        return 'Processing';
      case 'shipped':
        return 'Legacy order';
      case 'delivered':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      default:
        return status;
    }
  }

  bool get isTerminal => status == 'delivered' || status == 'cancelled';
  bool get canProcess => status == 'pending' && (paymentMethod == 'direct' || isPaid);
  bool get canShip => false;
  // MUDAY does not coordinate handover or delivery; buyers and sellers meet independently.
  bool get canDeliver => false;

  factory OrderFulfillmentModel.fromJson(Map<String, dynamic> json) {
    List<OrderFulfillmentItem> parsedItems = [];
    final rawItems = json['items'];
    if (rawItems is List) {
      parsedItems = rawItems
          .whereType<Map<String, dynamic>>()
          .map((item) => OrderFulfillmentItem.fromJson(item))
          .toList();
    }

    DateTime parseDate(dynamic val) {
      if (val == null) return DateTime.now();
      try {
        return DateTime.parse(val.toString());
      } catch (_) {
        return DateTime.now();
      }
    }

    DateTime? parseNullableDate(dynamic val) {
      if (val == null) return null;
      try {
        return DateTime.parse(val.toString());
      } catch (_) {
        return null;
      }
    }

    double parseDouble(dynamic val) {
      if (val == null) return 0.0;
      if (val is num) return val.toDouble();
      return double.tryParse(val.toString()) ?? 0.0;
    }

    final rawShippingAddress = json['shipping_address'] ?? json['shippingAddress'];
    final Map<String, dynamic>? shippingAddress = rawShippingAddress is Map
        ? Map<String, dynamic>.from(rawShippingAddress)
        : null;

    return OrderFulfillmentModel(
      id: json['id']?.toString() ?? json['fulfillment_id']?.toString() ?? '',
      orderId: json['order_id']?.toString() ?? '',
      sellerId: json['seller_id']?.toString() ?? '',
      status: (json['status'] ?? json['fulfillment_status'] ?? 'processing').toString().toLowerCase(),
      items: parsedItems,
      subtotal: parseDouble(json['subtotal']),
      trackingNumber: json['tracking_number']?.toString(),
      shippingCarrier: json['shipping_carrier']?.toString(),
      fulfillmentNotes: json['fulfillment_notes']?.toString(),
      shippedAt: parseNullableDate(json['shipped_at']),
      deliveredAt: parseNullableDate(json['delivered_at']),
      cancelledAt: parseNullableDate(json['cancelled_at']),
      createdAt: parseDate(json['created_at']),
      orderCreatedAt: parseNullableDate(json['order_created_at']),
      orderStatus: json['order_status']?.toString(),
      isPaid: json['is_paid'] == true || json['is_paid'] == 'true',
      currency: json['currency']?.toString() ?? 'ETB',
      paymentMethod: json['payment_method']?.toString() ?? 'unknown',
      buyerName: json['buyer_name']?.toString(),
      buyerDisplayName: json['buyer_display_name']?.toString(),
      shippingAddress: shippingAddress,
      directSettlementMethod: json['direct_settlement_method']?.toString(),
      directSettlementAmount: json['direct_settlement_amount'] == null ? null : parseDouble(json['direct_settlement_amount']),
      directSettlementConfirmedAt: parseNullableDate(json['direct_settlement_confirmed_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'order_id': orderId,
      'seller_id': sellerId,
      'status': status,
      'items': items.map((i) => i.toJson()).toList(),
      'subtotal': subtotal,
      'tracking_number': trackingNumber,
      'shipping_carrier': shippingCarrier,
      'fulfillment_notes': fulfillmentNotes,
      'shipped_at': shippedAt?.toIso8601String(),
      'delivered_at': deliveredAt?.toIso8601String(),
      'cancelled_at': cancelledAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'order_created_at': orderCreatedAt?.toIso8601String(),
      'order_status': orderStatus,
      'is_paid': isPaid,
      'currency': currency,
      'payment_method': paymentMethod,
      'buyer_name': buyerName,
      'buyer_display_name': buyerDisplayName,
      'shipping_address': shippingAddress,
      'direct_settlement_method': directSettlementMethod,
      'direct_settlement_amount': directSettlementAmount,
      'direct_settlement_confirmed_at': directSettlementConfirmedAt?.toIso8601String(),
    };
  }
}

class OrderFulfillmentItem {
  final String? product;
  final String? productId;
  final String name;
  final int qty;
  final double price;
  final String image;

  const OrderFulfillmentItem({
    this.product,
    this.productId,
    required this.name,
    required this.qty,
    required this.price,
    this.image = '',
  });

  double get total => price * qty;
  String get title => name;
  int get quantity => qty;
  String get imageUrl => image;

  factory OrderFulfillmentItem.fromJson(Map<String, dynamic> json) {
    return OrderFulfillmentItem(
      product: json['product']?.toString(),
      productId: json['product_id']?.toString() ?? json['id']?.toString(),
      name: json['name']?.toString() ?? 'Product',
      qty: int.tryParse(json['qty']?.toString() ?? '') ?? 1,
      price: (json['price'] is num)
          ? (json['price'] as num).toDouble()
          : (double.tryParse(json['price']?.toString() ?? '') ?? 0.0),
      image: json['image']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (product != null) 'product': product,
      if (productId != null) 'product_id': productId,
      'name': name,
      'qty': qty,
      'price': price,
      'image': image,
    };
  }
}
