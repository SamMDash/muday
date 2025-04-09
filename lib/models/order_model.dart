import 'package:intl/intl.dart';

class OrderModel {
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
  final String? trackingNumber;

  OrderModel({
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
    this.trackingNumber,
  });

  // Getters for derived properties
  String get statusText {
    if (isDelivered) return 'Delivered';
    if (isPaid) return 'Processing';
    return 'Pending';
  }

  bool get isInProgress => isPaid && !isDelivered;
  
  String get formattedDate => DateFormat('MMM d, yyyy').format(createdAt);
  
  String get formattedTotal => '\$${totalPrice.toStringAsFixed(2)}';

  // Factory constructor to create an OrderModel from JSON
  factory OrderModel.fromJson(Map<String, dynamic> json) {
    // Convert orderItems from JSON
    List<OrderItem> items = [];
    if (json['orderItems'] != null && json['orderItems'] is List) {
      items = (json['orderItems'] as List)
          .map((itemJson) => OrderItem.fromJson(itemJson))
          .toList();
    }

    // Parse dates
    DateTime? paidAt = json['paidAt'] != null
        ? DateTime.parse(json['paidAt'].toString())
        : null;
    
    DateTime? deliveredAt = json['deliveredAt'] != null
        ? DateTime.parse(json['deliveredAt'].toString())
        : null;
    
    DateTime createdAt = json['createdAt'] != null
        ? DateTime.parse(json['createdAt'].toString())
        : DateTime.now();

    return OrderModel(
      id: json['_id'] ?? json['id'] ?? '',
      orderItems: items,
      shippingAddress: ShippingAddress.fromJson(json['shippingAddress'] ?? {}),
      paymentMethod: json['paymentMethod'] ?? 'Not specified',
      paymentResult: json['paymentResult'] != null
          ? PaymentResult.fromJson(json['paymentResult'])
          : null,
      taxPrice: double.tryParse(json['taxPrice'].toString()) ?? 0.0,
      shippingPrice: double.tryParse(json['shippingPrice'].toString()) ?? 0.0,
      totalPrice: double.tryParse(json['totalPrice'].toString()) ?? 0.0,
      isPaid: json['isPaid'] ?? false,
      paidAt: paidAt,
      isDelivered: json['isDelivered'] ?? false,
      deliveredAt: deliveredAt,
      createdAt: createdAt,
      status: json['status'] ?? (json['isDelivered'] ? 'delivered' : 
                               (json['isPaid'] ? 'processing' : 'pending')),
      trackingNumber: json['trackingNumber'],
    );
  }

  // Method to convert OrderModel to JSON
  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'orderItems': orderItems.map((item) => item.toJson()).toList(),
      'shippingAddress': shippingAddress.toJson(),
      'paymentMethod': paymentMethod,
      'paymentResult': paymentResult?.toJson(),
      'taxPrice': taxPrice,
      'shippingPrice': shippingPrice,
      'totalPrice': totalPrice,
      'isPaid': isPaid,
      'paidAt': paidAt?.toIso8601String(),
      'isDelivered': isDelivered,
      'deliveredAt': deliveredAt?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'status': status,
      'trackingNumber': trackingNumber,
    };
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
    return OrderItem(
      id: json['_id'] ?? json['id'] ?? '',
      name: json['name'] ?? 'Unknown Item',
      qty: int.tryParse(json['qty'].toString()) ?? 1,
      image: json['image'] ?? '',
      price: double.tryParse(json['price'].toString()) ?? 0.0,
      product: json['product']?.toString(),
    );
  }

  // Method to convert OrderItem to JSON
  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'name': name,
      'qty': qty,
      'image': image,
      'price': price,
      'product': product,
    };
  }
}

class ShippingAddress {
  final String address;
  final String city;
  final String postalCode;
  final String country;
  final String? state;
  final String? phoneNumber;

  ShippingAddress({
    required this.address,
    required this.city,
    required this.postalCode,
    required this.country,
    this.state,
    this.phoneNumber,
  });

  // Get full address as a formatted string
  String get fullAddress {
    final buffer = StringBuffer();
    buffer.write(address);
    
    if (city.isNotEmpty) {
      buffer.write(', $city');
    }
    
    if (state != null && state!.isNotEmpty) {
      buffer.write(', $state');
    }
    
    if (postalCode.isNotEmpty) {
      buffer.write(', $postalCode');
    }
    
    if (country.isNotEmpty) {
      buffer.write(', $country');
    }
    
    return buffer.toString();
  }

  // Factory constructor to create a ShippingAddress from JSON
  factory ShippingAddress.fromJson(Map<String, dynamic> json) {
    return ShippingAddress(
      address: json['address'] ?? '',
      city: json['city'] ?? '',
      postalCode: json['postalCode'] ?? '',
      country: json['country'] ?? '',
      state: json['state'],
      phoneNumber: json['phoneNumber'],
    );
  }

  // Method to convert ShippingAddress to JSON
  Map<String, dynamic> toJson() {
    return {
      'address': address,
      'city': city,
      'postalCode': postalCode,
      'country': country,
      'state': state,
      'phoneNumber': phoneNumber,
    };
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
      id: json['id'] ?? '',
      status: json['status'] ?? '',
      updateTime: json['update_time'] ?? '',
      emailAddress: json['email_address'],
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
}

// State class for the OrderProvider
class OrderState {
  final List<OrderModel> orders;
  final bool isLoading;
  final String? error;

  OrderState({
    required this.orders,
    required this.isLoading,
    this.error,
  });

  OrderState copyWith({
    List<OrderModel>? orders,
    bool? isLoading,
    String? error,
  }) {
    return OrderState(
      orders: orders ?? this.orders,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}