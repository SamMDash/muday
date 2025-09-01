import 'package:intl/intl.dart';
import 'package:logging/logging.dart';

// Logger for this file
final _logger = Logger('OrderModel');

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
  
  // Cancellation and returns fields
  final bool isCancelled;
  final DateTime? cancelledAt;
  final String? cancellationReason;
  final bool isReturned;
  final DateTime? returnRequestedAt;
  final String? returnReason;
  final String? returnStatus; // pending, approved, rejected, completed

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
    // Cancellation and returns defaults
    this.isCancelled = false,
    this.cancelledAt,
    this.cancellationReason,
    this.isReturned = false,
    this.returnRequestedAt,
    this.returnReason,
    this.returnStatus,
  });

  // Getters for derived properties
  String get statusText {
    if (isCancelled) return 'Cancelled';
    if (isReturned) {
      switch (returnStatus?.toLowerCase()) {
        case 'pending':
          return 'Return Requested';
        case 'approved':
          return 'Return Approved';
        case 'completed':
          return 'Returned';
        default:
          return 'Return in Progress';
      }
    }
    if (isDelivered) return 'Delivered';
    if (isPaid) return 'Processing';
    return 'Pending';
  }

  bool get isInProgress => isPaid && !isDelivered && !isCancelled && !isReturned;
  
  // Order can be cancelled if it's not yet shipped and not already cancelled/returned
  bool get canBeCancelled => !isCancelled && !isReturned && !isShipped && !isDelivered;
  
  // Order can be returned if it's delivered and not already cancelled/returned
  bool get canBeReturned => isDelivered && !isCancelled && !isReturned;
  
  String get formattedDate => DateFormat('MMM d, yyyy').format(createdAt);
  
  String get formattedTotal => '\$${totalPrice.toStringAsFixed(2)}';

  // Returns true if the status values match any of the shipping statuses
  bool get isShipped => status.toLowerCase() == 'shipped' || 
                       trackingNumber != null;

  // Returns a user-friendly order ID (first 8 chars)
  String get shortId => id.length > 8 ? id.substring(0, 8).toUpperCase() : id.toUpperCase();

  // Check if order has been completed (delivered, cancelled, or returned)
  bool get isCompleted => isDelivered || isCancelled || (isReturned && returnStatus == 'completed');

  // Factory constructor to create an OrderModel from JSON
  factory OrderModel.fromJson(Map<String, dynamic> json) {
    try {
      // Convert orderItems from JSON
      List<OrderItem> items = [];
      if (json['orderItems'] != null && json['orderItems'] is List) {
        items = (json['orderItems'] as List)
            .map((itemJson) => OrderItem.fromJson(itemJson))
            .toList();
      }

      // Parse dates - handle various formats safely
      DateTime? paidAt;
      if (json['paidAt'] != null) {
        try {
          paidAt = DateTime.parse(json['paidAt'].toString());
        } catch (e) {
          // Fallback for alternative date formats
          paidAt = null;
        }
      }
      
      DateTime? deliveredAt;
      if (json['deliveredAt'] != null) {
        try {
          deliveredAt = DateTime.parse(json['deliveredAt'].toString());
        } catch (e) {
          // Fallback for alternative date formats
          deliveredAt = null;
        }
      }
      
      DateTime createdAt;
      if (json['createdAt'] != null) {
        try {
          createdAt = DateTime.parse(json['createdAt'].toString());
        } catch (e) {
          // Fallback for missing or invalid date
          createdAt = DateTime.now();
        }
      } else {
        createdAt = DateTime.now();
      }

      // Parse the status from JSON or derive it from other properties
      String status = 'pending';
      if (json['status'] != null && json['status'].toString().isNotEmpty) {
        status = json['status'].toString().toLowerCase();
      } else {
        // Derive status if not explicitly provided
        if (json['isDelivered'] == true) {
          status = 'delivered';
        } else if (json['isPaid'] == true) {
          status = 'processing';
        }
      }
      
      // Parse cancellation and return dates
      DateTime? cancelledAt;
      if (json['cancelledAt'] != null) {
        try {
          cancelledAt = DateTime.parse(json['cancelledAt'].toString());
        } catch (e) {
          cancelledAt = null;
        }
      }
      
      DateTime? returnRequestedAt;
      if (json['returnRequestedAt'] != null) {
        try {
          returnRequestedAt = DateTime.parse(json['returnRequestedAt'].toString());
        } catch (e) {
          returnRequestedAt = null;
        }
      }

      return OrderModel(
        id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
        orderItems: items,
        shippingAddress: ShippingAddress.fromJson(json['shippingAddress'] ?? {}),
        paymentMethod: json['paymentMethod'] ?? 'Not specified',
        paymentResult: json['paymentResult'] != null
            ? PaymentResult.fromJson(json['paymentResult'])
            : null,
        taxPrice: _parseDouble(json['taxPrice'], 0.0),
        shippingPrice: _parseDouble(json['shippingPrice'], 0.0),
        totalPrice: _parseDouble(json['totalPrice'], 0.0),
        isPaid: json['isPaid'] ?? false,
        paidAt: paidAt,
        isDelivered: json['isDelivered'] ?? false,
        deliveredAt: deliveredAt,
        createdAt: createdAt,
        status: status,
        trackingNumber: json['trackingNumber']?.toString(),
        // Cancellation and returns fields
        isCancelled: json['isCancelled'] ?? false,
        cancelledAt: cancelledAt,
        cancellationReason: json['cancellationReason']?.toString(),
        isReturned: json['isReturned'] ?? false,
        returnRequestedAt: returnRequestedAt,
        returnReason: json['returnReason']?.toString(),
        returnStatus: json['returnStatus']?.toString(),
      );
    } catch (e) {
      // Log the error for debugging but return a valid object
      _logger.warning('Error parsing OrderModel: $e');
      // Return a minimal valid object
      return OrderModel(
        id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
        orderItems: [],
        shippingAddress: ShippingAddress.fromJson({}),
        paymentMethod: 'Not specified',
        taxPrice: 0.0,
        shippingPrice: 0.0,
        totalPrice: 0.0,
        isPaid: false,
        isDelivered: false,
        createdAt: DateTime.now(),
        status: 'error',
        // Cancellation and returns defaults
        isCancelled: false,
        isReturned: false,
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
      // Cancellation and returns fields
      'isCancelled': isCancelled,
      'cancelledAt': cancelledAt?.toIso8601String(),
      'cancellationReason': cancellationReason,
      'isReturned': isReturned,
      'returnRequestedAt': returnRequestedAt?.toIso8601String(),
      'returnReason': returnReason,
      'returnStatus': returnStatus,
    };
  }

  // Create a copy of this OrderModel with optional field updates
  OrderModel copyWith({
    String? id,
    List<OrderItem>? orderItems,
    ShippingAddress? shippingAddress,
    String? paymentMethod,
    PaymentResult? paymentResult,
    double? taxPrice,
    double? shippingPrice,
    double? totalPrice,
    bool? isPaid,
    DateTime? paidAt,
    bool? isDelivered,
    DateTime? deliveredAt,
    DateTime? createdAt,
    String? status,
    String? trackingNumber,
    // Cancellation and returns fields
    bool? isCancelled,
    DateTime? cancelledAt,
    String? cancellationReason,
    bool? isReturned,
    DateTime? returnRequestedAt,
    String? returnReason,
    String? returnStatus,
  }) {
    return OrderModel(
      id: id ?? this.id,
      orderItems: orderItems ?? this.orderItems,
      shippingAddress: shippingAddress ?? this.shippingAddress,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentResult: paymentResult ?? this.paymentResult,
      taxPrice: taxPrice ?? this.taxPrice,
      shippingPrice: shippingPrice ?? this.shippingPrice,
      totalPrice: totalPrice ?? this.totalPrice,
      isPaid: isPaid ?? this.isPaid,
      paidAt: paidAt ?? this.paidAt,
      isDelivered: isDelivered ?? this.isDelivered,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      trackingNumber: trackingNumber ?? this.trackingNumber,
      // Cancellation and returns fields
      isCancelled: isCancelled ?? this.isCancelled,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      isReturned: isReturned ?? this.isReturned,
      returnRequestedAt: returnRequestedAt ?? this.returnRequestedAt,
      returnReason: returnReason ?? this.returnReason,
      returnStatus: returnStatus ?? this.returnStatus,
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
        id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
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
      '_id': id,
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
      address: json['address']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      postalCode: json['postalCode']?.toString() ?? '',
      country: json['country']?.toString() ?? '',
      state: json['state']?.toString(),
      phoneNumber: json['phoneNumber']?.toString(),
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

  // Create a copy of this ShippingAddress with optional field updates
  ShippingAddress copyWith({
    String? address,
    String? city,
    String? postalCode,
    String? country,
    String? state,
    String? phoneNumber,
  }) {
    return ShippingAddress(
      address: address ?? this.address,
      city: city ?? this.city,
      postalCode: postalCode ?? this.postalCode,
      country: country ?? this.country,
      state: state ?? this.state,
      phoneNumber: phoneNumber ?? this.phoneNumber,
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