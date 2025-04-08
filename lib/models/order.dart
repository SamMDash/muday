import 'package:zemen/models/cart_item.dart';

class OrderItem {
  final String id;
  final String productId;
  final String name;
  final int quantity;
  final double price;
  final String imageUrl;

  OrderItem({
    required this.id,
    required this.productId,
    required this.name,
    required this.quantity,
    required this.price,
    required this.imageUrl,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      id: json['_id'] ?? json['id'] ?? '',
      productId: json['product'] ?? '',
      name: json['name'] ?? '',
      quantity: json['qty'] ?? 0,
      price: (json['price'] ?? 0).toDouble(),
      imageUrl: json['image'] ?? '',
    );
  }
}

class ShippingAddress {
  final String address;
  final String city;
  final String postalCode;
  final String country;

  ShippingAddress({
    required this.address,
    required this.city,
    required this.postalCode,
    required this.country,
  });

  factory ShippingAddress.fromJson(Map<String, dynamic> json) {
    return ShippingAddress(
      address: json['address'] ?? '',
      city: json['city'] ?? '',
      postalCode: json['postalCode'] ?? '',
      country: json['country'] ?? '',
    );
  }
}

class PaymentResult {
  final String id;
  final String status;
  final String updateTime;
  final String emailAddress;

  PaymentResult({
    required this.id,
    required this.status,
    required this.emailAddress,
    this.updateTime = '',
  });

  factory PaymentResult.fromJson(Map<String, dynamic> json) {
    return PaymentResult(
      id: json['id'] ?? '',
      status: json['status'] ?? '',
      updateTime: json['update_time'] ?? '',
      emailAddress: json['email_address'] ?? '',
    );
  }
}

class Order {
  final String id;
  final List<OrderItem> orderItems;
  final ShippingAddress shippingAddress;
  final String paymentMethod;
  final PaymentResult? paymentResult;
  final double taxPrice;
  final double shippingPrice;
  final double totalPrice;
  final bool isPaid;
  final DateTime? paidAt;
  final bool isDelivered;
  final DateTime? deliveredAt;
  final DateTime createdAt;
  final String status;

  Order({
    required this.id,
    required this.orderItems,
    required this.shippingAddress,
    required this.paymentMethod,
    this.paymentResult,
    required this.taxPrice,
    required this.shippingPrice,
    required this.totalPrice,
    required this.isPaid,
    this.paidAt,
    required this.isDelivered,
    this.deliveredAt,
    required this.createdAt,
    required this.status,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    // Parse order items
    List<OrderItem> items = [];
    if (json['orderItems'] != null) {
      items = (json['orderItems'] as List)
          .map((item) => OrderItem.fromJson(item))
          .toList();
    }

    // Parse payment result if available
    PaymentResult? paymentResult;
    if (json['paymentResult'] != null) {
      paymentResult = PaymentResult.fromJson(json['paymentResult']);
    }

    return Order(
      id: json['_id'] ?? '',
      orderItems: items,
      shippingAddress: ShippingAddress.fromJson(json['shippingAddress'] ?? {}),
      paymentMethod: json['paymentMethod'] ?? '',
      paymentResult: paymentResult,
      taxPrice: (json['taxPrice'] ?? 0).toDouble(),
      shippingPrice: (json['shippingPrice'] ?? 0).toDouble(),
      totalPrice: (json['totalPrice'] ?? 0).toDouble(),
      isPaid: json['isPaid'] ?? false,
      paidAt: json['paidAt'] != null ? DateTime.parse(json['paidAt']) : null,
      isDelivered: json['isDelivered'] ?? false,
      deliveredAt: json['deliveredAt'] != null ? DateTime.parse(json['deliveredAt']) : null,
      createdAt: DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()),
      status: json['status'] ?? getStatusFromDelivery(json['isDelivered'] ?? false, json['isPaid'] ?? false),
    );
  }

  // Helper method to determine status based on delivery and payment status
  static String getStatusFromDelivery(bool isDelivered, bool isPaid) {
    if (isDelivered) return 'Delivered';
    if (isPaid) return 'Shipped';
    return 'Processing';
  }
}