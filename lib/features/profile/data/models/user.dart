class User {
  final String id;
  final String name;
  final String email;
  final String displayName;
  final String role;
  final String? photoUrl; // Adding optional photo URL field
  final String? phoneNumber; // Phone number for all users
  final Map<String, dynamic>? sellerProfile; // Seller-specific profile data
  final bool registrationFeePaid; // Registration fee payment status

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.displayName,
    required this.role,
    this.photoUrl, // Optional parameter for profile photo
    this.phoneNumber, // Optional phone number
    this.sellerProfile, // Optional seller profile data
    this.registrationFeePaid = false, // Default to not paid
  });
  factory User.fromJson(Map<String, dynamic> json) {
    // Use proper logger instead of print statements
    final id = json['id']?.toString() ?? json['_id']?.toString() ?? '';

    // Safely extract seller profile (can be a Map or a List containing a Map)
    Map<String, dynamic>? sellerProfileMap;
    final rawSeller = json['seller_profile'] ?? json['seller_profiles'] ?? json['sellerProfile'] ?? json['sellerProfiles'];
    if (rawSeller is Map) {
      sellerProfileMap = Map<String, dynamic>.from(rawSeller);
    } else if (rawSeller is List && rawSeller.isNotEmpty) {
      sellerProfileMap = Map<String, dynamic>.from(rawSeller.first);
    }

    // Convert snake_case keys in sellerProfile to camelCase for consistency
    if (sellerProfileMap != null) {
      final convertedMap = <String, dynamic>{};
      sellerProfileMap.forEach((key, value) {
        // Convert snake_case to camelCase
        final camelKey = key.replaceAllMapped(
          RegExp(r'_([a-z])'),
          (match) => match.group(1)!.toUpperCase(),
        );
        convertedMap[camelKey] = value;
      });
      sellerProfileMap = convertedMap;
    }

    // Safely extract buyer profile or registration fee status (can be a Map or a List containing a Map)
    bool isPaid = false;
    final rawBuyer = json['buyer_profile'] ?? json['buyer_profiles'] ?? json['buyerProfile'] ?? json['buyerProfiles'];
    dynamic rawRegPaid;
    if (rawBuyer is Map) {
      rawRegPaid = rawBuyer['registration_fee_paid'];
    } else if (rawBuyer is List && rawBuyer.isNotEmpty) {
      rawRegPaid = rawBuyer.first['registration_fee_paid'];
    }
    
    // Fallbacks if not found under buyer profile
    rawRegPaid ??= json['registration_fee_paid'] ?? json['registrationFeePaid'];
    isPaid = _parseBool(rawRegPaid);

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
      phoneNumber: (json['phone_number'] ?? json['phoneNumber'])?.toString(),
      sellerProfile: sellerProfileMap,
      registrationFeePaid: isPaid,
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
      'phoneNumber': phoneNumber,
      'sellerProfile': sellerProfile,
      'registrationFeePaid': registrationFeePaid,
    };
  }

  User copyWith({
    String? name,
    String? email,
    String? displayName,
    String? role,
    String? photoUrl,
    String? phoneNumber,
    Map<String, dynamic>? sellerProfile,
    bool? registrationFeePaid,
  }) {
    return User(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      photoUrl: photoUrl ?? this.photoUrl,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      sellerProfile: sellerProfile ?? this.sellerProfile,
      registrationFeePaid: registrationFeePaid ?? this.registrationFeePaid,
    );
  }

  bool get isAdmin => role == 'admin';
  bool get isSeller => role == 'seller';
  bool get isBuyer => role == 'buyer';
}
