class User {
  final String id;
  final String name;
  final String email;
  final String displayName;
  final String role;
  final String? photoUrl; // Adding optional photo URL field
  final Map<String, dynamic>? sellerProfile; // Seller-specific profile data

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.displayName,
    required this.role,
    this.photoUrl, // Optional parameter for profile photo
    this.sellerProfile, // Optional seller profile data
  });
  factory User.fromJson(Map<String, dynamic> json) {
    // Use proper logger instead of print statements
    final id = json['id']?.toString() ?? json['_id']?.toString() ?? '';
    return User(
      id: id,
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      displayName:
          json['displayName']?.toString() ?? json['name']?.toString() ?? '',
      role: json['role']?.toString() ?? 'buyer',
      photoUrl: json['photoUrl']?.toString(),
      sellerProfile: json['sellerProfile'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'displayName': displayName,
      'role': role,
      'photoUrl': photoUrl, // Added photoUrl field
      'sellerProfile': sellerProfile,
    };
  }

  bool get isAdmin => role == 'admin';
  bool get isSeller => role == 'seller';
  bool get isBuyer => role == 'buyer';
}
