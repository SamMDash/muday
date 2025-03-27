class CartItem {
  final String id;
  final String productId;
  final String name;
  final double price;
  final int quantity;
  final String imageUrl;
  final String description; // Added field
  final String category; // Added field
  final List<String> color; // Added field
  final List<String> images; // Added field
  final String brand; // Added field
  final int countInStock; // Added field
  final int numReviews; // Added field
  final double rating; // Added field
  final String material; // Added field

  CartItem({
    required this.id,
    required this.productId,
    required this.name,
    required this.price,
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
    required this.material,
  });

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      id: json['_id'],
      productId: json['product'],
      name: json['name'],
      price: json['price'].toDouble(),
      quantity: json['qty'],
      imageUrl: json['image'],
      description: json['description'],
      category: json['category'],
      color: List<String>.from(json['color']),
      images: List<String>.from(json['images']),
      brand: json['brand'],
      countInStock: json['countInStock'],
      numReviews: json['numReviews'],
      rating: json['rating'].toDouble(),
      material: json['material'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'product': productId,
      'name': name,
      'price': price,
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
      'material': material,
    };
  }
}