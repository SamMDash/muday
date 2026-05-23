class User {
  final String id;
  final String name;
  final String email;
  final String displayName;
  final String role;
  final String? photoUrl; // Adding optional photo URL field
  final Map<String, dynamic>? sellerProfile; // Seller-specific profile data
  final bool registrationFeePaid; // Registration fee payment status

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.displayName,
    required this.role,
    this.photoUrl, // Optional parameter for profile photo
    this.sellerProfile, // Optional seller profile data
    this.registrationFeePaid = false, // Default to not paid
  });
  factory User.fromJson(Map<String, dynamic> json) {
    // Use proper logger instead of print statements
    final id = json['id']?.toString() ?? json['_id']?.toString() ?? '';
    return User(
      id: id,
      name: (json['name'] ?? json['full_name'])?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      displayName: (json['display_name'] ??
              json['displayName'] ??
              json['full_name'] ??
              json['name'] ??
              json['email']?.toString().split('@').first)
          ?.toString() ??
          '',
      role: json['role']?.toString() ?? 'buyer',
      photoUrl: (json['photo_url'] ?? json['photoUrl'] ?? json['avatar_url'])
          ?.toString(),
      sellerProfile: (json['seller_profile'] ?? json['sellerProfile'])
          as Map<String, dynamic>?,
      registrationFeePaid: _parseBool(
        json['buyer_profile']?['registration_fee_paid'] ??
        json['registration_fee_paid'] ??
        json['registrationFeePaid'],
      ),
    );
  }

  static bool _parseBool(dynamic value) {
    if (value == null) return false;
    if (value is bool) return value;
    if (value is String) {
      return value.toLowerCase() == 'true' || value == '1';
    }
    if (value is int) {
      return value == 1;
    }
    return false;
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
      'registrationFeePaid': registrationFeePaid,
    };
  }

  bool get isAdmin => role == 'admin';
  bool get isSeller => role == 'seller';
  bool get isBuyer => role == 'buyer';
}
