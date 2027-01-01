import 'package:flutter/foundation.dart';

/// Model representing a single item in the cart
/// Includes product details, quantity, and metadata for UI/analytics
@immutable
class CartItem {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CartItem &&
          runtimeType == other.runtimeType &&
          _basicPropertiesEqual(other) &&
          _productDetailsEqual(other) &&
          _metadataEqual(other));

  @override
  int get hashCode => Object.hash(
    id,
    productId,
    name,
    price,
    currency,
    quantity,
    imageUrl,
    description,
    category,
    color,
    images,
    brand,
    countInStock,
    numReviews,
    rating,
    manufacturer,
    discount,
    isNew,
  );
  final String id;
  final String productId;
  final String name;
  final double price;
  final String currency; // Currency code for the product (e.g., 'USD', 'ETB')
  final int quantity;
  final String imageUrl;
  final String description; // Added field
  final String category; // Added field
  final List<String> color; // Added field (renamed from colors for consistency)
  final List<String> images; // Added field
  final String brand; // Added field
  final int countInStock; // Added field
  final int numReviews; // Added field
  final double rating; // Added field
  final String manufacturer; // Added field
  final double discount; // Added field for product discount
  final bool isNew; // Added field to indicate if product is new
  const CartItem({
    required this.id,
    required this.productId,
    required this.name,
    required this.price,
    this.currency = 'ETB', // Default to ETB (Ethiopian Birr)
    required this.quantity,
    required this.imageUrl,
    required this.description,
    required this.category,
    required this.color,
    required this.images,
    required this.brand,
    required this.countInStock,
    required this.numReviews,
    required this.rating,
    this.manufacturer = '',
    this.discount = 0.0, // Default to 0 if not specified
    this.isNew = false, // Default to false if not specified
  });
  // Add copyWith method to allow creating a new instance with modified properties
  CartItem copyWith({
    String? id,
    String? productId,
    String? name,
    double? price,
    String? currency,
    int? quantity,
    String? imageUrl,
    String? description,
    String? category,
    List<String>? color,
    List<String>? images,
    String? brand,
    int? countInStock,
    int? numReviews,
    double? rating,
    String? manufacturer,
    double? discount,
    bool? isNew,
  }) {
    return CartItem(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      name: name ?? this.name,
      price: price ?? this.price,
      currency: currency ?? this.currency,
      quantity: quantity ?? this.quantity,
      imageUrl: imageUrl ?? this.imageUrl,
      description: description ?? this.description,
      category: category ?? this.category,
      color: color ?? this.color,
      images: images ?? this.images,
      brand: brand ?? this.brand,
      countInStock: countInStock ?? this.countInStock,
      numReviews: numReviews ?? this.numReviews,
      rating: rating ?? this.rating,
      manufacturer: manufacturer ?? this.manufacturer,
      discount: discount ?? this.discount,
      isNew: isNew ?? this.isNew,
    );
  }

  factory CartItem.fromJson(Map<String, dynamic> json) {
    // Handle when the product is a full object instead of just an ID
    dynamic productData = json['product'];
    String productId;
    String name = '';
    double price = 0.0;
    String currency = 'ETB'; // Default currency
    String description = '';
    String category = '';
    List<String> color = [];
    List<String> images = [];
    String brand = '';
    int countInStock = -1;
    int numReviews = 0;
    double rating = 0.0;
    String manufacturer = '';
    String imageUrl = '';
    double discount = 0.0; // Added discount field
    bool isNew = false; // Added isNew field

    // If product is a Map (full object), extract all the data from it
    if (productData is Map<String, dynamic>) {
      productId = (productData['_id'] ?? productData['id'] ?? '').toString();
      name = productData['name'] ?? '';
      price = _toDouble(productData['price']);
      currency = productData['currency'] ?? 'ETB'; // Extract currency
      description = productData['description'] ?? '';
      category = productData['category'] ?? '';

      // Handle color array
      if (productData['color'] is List) {
        color = List<String>.from(
          productData['color'].map((c) => c?.toString() ?? ''),
        );
      }

      // Handle images array
      if (productData['images'] is List) {
        images = List<String>.from(
          productData['images'].map((img) => img?.toString() ?? ''),
        );
      }

      brand = productData['brand'] ?? '';
      countInStock = _resolveStock(
        productData['countInStock'] ??
            productData['count_in_stock'] ??
            json['countInStock'] ??
            json['count_in_stock'],
        productData['availabilityStatus'] ??
            productData['availability_status'] ??
            json['availabilityStatus'] ??
            json['availability_status'],
      );
      numReviews = _toInt(productData['numReviews']);
      rating = _toDouble(productData['rating']);
      manufacturer = productData['manufacturer'] ?? '';
      discount = _toDouble(productData['discount']); // Extract discount
      isNew = productData['isNew'] ?? false; // Extract isNew

      // Set imageUrl from the first image if available
      if (images.isNotEmpty) {
        imageUrl = images[0];
      }
    } else {
      // If product is just an ID string
      productId = productData?.toString() ?? '';

      // Use other fields directly from the json if available
      name = json['name'] ?? '';
      price = _toDouble(json['price']);
      currency = json['currency'] ?? 'ETB'; // Extract currency from json
      description = json['description'] ?? '';
      category = json['category'] ?? '';

      // Handle possible null for arrays
      if (json['color'] is List) {
        color = List<String>.from(
          json['color'].map((c) => c?.toString() ?? ''),
        );
      }

      if (json['images'] is List) {
        images = List<String>.from(
          json['images'].map((img) => img?.toString() ?? ''),
        );
      }

      brand = json['brand'] ?? '';
      countInStock = _resolveStock(
        json['countInStock'] ?? json['count_in_stock'],
        json['availabilityStatus'] ?? json['availability_status'],
      );
      numReviews = _toInt(json['numReviews']);
      rating = _toDouble(json['rating']);
      manufacturer = json['manufacturer'] ?? '';
      discount = _toDouble(json['discount']); // Extract discount
      isNew = json['isNew'] ?? false; // Extract isNew
      imageUrl = json['image'] ?? '';
    }
    return CartItem(
      id: json['_id'] ?? '',
      productId: productId,
      name: name,
      price: price,
      currency: currency, // Include currency
      quantity: _toInt(json['qty']),
      imageUrl: imageUrl,
      description: description,
      category: category,
      color: color,
      images: images,
      brand: brand,
      countInStock: countInStock,
      numReviews: numReviews,
      rating: rating,
      manufacturer: manufacturer,
      discount: discount, // Include discount
      isNew: isNew, // Include isNew
    );
  }

  // Getter properties for compatibility with ProductGrid
  List<String> get colors => color; // Alias for compatibility

  // Missing stock is unknown (-1), not zero. Explicit unavailable statuses
  // and an explicit zero quantity are treated as unavailable.
  static int _resolveStock(dynamic rawStock, dynamic rawAvailability) {
    final status = rawAvailability?.toString().trim().toLowerCase();
    if (status == 'out_of_stock' || status == 'sold') return 0;
    if (rawStock == null) return status == 'limited' ? 0 : -1;
    return _toInt(rawStock);
  }

  // Helper methods to safely convert values
  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    if (value is double) return value.toInt();
    return 0;
  }

  static double _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'product': productId,
      'name': name,
      'price': price,
      'currency': currency, // Include currency
      'qty': quantity,
      'image': imageUrl,
      'description': description,
      'category': category,
      'color': color,
      'images': images,
      'brand': brand,
      'countInStock': countInStock,
      'numReviews': numReviews,
      'rating': rating,
      'manufacturer': manufacturer,
      'discount': discount, // Include discount
      'isNew': isNew, // Include isNew
    };
  }

  // Helper methods for equality comparison
  bool _basicPropertiesEqual(CartItem other) {
    return id == other.id &&
        productId == other.productId &&
        name == other.name &&
        price == other.price &&
        currency == other.currency &&
        quantity == other.quantity &&
        imageUrl == other.imageUrl;
  }

  bool _productDetailsEqual(CartItem other) {
    return description == other.description &&
        category == other.category &&
        color == other.color &&
        images == other.images &&
        brand == other.brand &&
        manufacturer == other.manufacturer;
  }

  bool _metadataEqual(CartItem other) {
    return countInStock == other.countInStock &&
        numReviews == other.numReviews &&
        rating == other.rating &&
        discount == other.discount &&
        isNew == other.isNew;
  }
}
