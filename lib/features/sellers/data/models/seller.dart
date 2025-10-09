import 'package:zemen/app/config/config.dart';

/// Helper to construct full image URLs from relative paths
String _getFullImageUrl(String imageUrl) {
  if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) {
    return imageUrl; // Already a full URL
  }
  // Remove leading slash if present to avoid double slashes
  final path = imageUrl.startsWith('/') ? imageUrl.substring(1) : imageUrl;
  return '${ApiConfig.baseUrl}/$path';
}

/// Seller model representing a seller/brand profile
/// Maps to User model with role='seller' from the server
class Seller {
  final String id;
  final String name; // User's full name
  final String email;

  // Seller Profile Data
  final String businessName;
  final String businessCategory;
  final String? businessDescription;
  final String? businessLicense;
  final int? establishedYear;
  final List<String> specialties;

  // Business Address
  final String? street;
  final String? city;
  final String? region;
  final String? phone;

  // Business Images
  final List<String> businessImages;

  // Social Media
  final String? instagram;
  final String? facebook;
  final String? telegram;
  final String? website;

  // Business Hours
  final Map<String, Map<String, String>>? businessHours;

  // Metrics
  final double rating;
  final int totalSales;
  final bool isVerified;
  final DateTime? verificationDate;
  final DateTime? joinedMarketplaceAt;

  // Followers
  final int followerCount;

  Seller({
    required this.id,
    required this.name,
    required this.email,
    required this.businessName,
    required this.businessCategory,
    this.businessDescription,
    this.businessLicense,
    this.establishedYear,
    this.specialties = const [],
    this.street,
    this.city,
    this.region,
    this.phone,
    this.businessImages = const [],
    this.instagram,
    this.facebook,
    this.telegram,
    this.website,
    this.businessHours,
    this.rating = 0.0,
    this.totalSales = 0,
    this.isVerified = false,
    this.verificationDate,
    this.joinedMarketplaceAt,
    this.followerCount = 0,
  });

  factory Seller.fromJson(Map<String, dynamic> json) {
    final sellerProfile = json['sellerProfile'] as Map<String, dynamic>?;
    final businessAddress =
        sellerProfile?['businessAddress'] as Map<String, dynamic>?;
    final socialMedia = sellerProfile?['socialMedia'] as Map<String, dynamic>?;
    final businessHoursData =
        sellerProfile?['businessHours'] as Map<String, dynamic>?;

    // Parse business hours
    Map<String, Map<String, String>>? businessHours;
    if (businessHoursData != null) {
      businessHours = {};
      businessHoursData.forEach((day, hours) {
        if (hours is Map) {
          businessHours![day] = {
            'open': hours['open']?.toString() ?? '',
            'close': hours['close']?.toString() ?? '',
          };
        }
      });
    }

    return Seller(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      businessName: sellerProfile?['businessName']?.toString() ?? '',
      businessCategory: sellerProfile?['businessCategory']?.toString() ?? '',
      businessDescription: sellerProfile?['businessDescription']?.toString(),
      businessLicense: sellerProfile?['businessLicense']?.toString(),
      establishedYear: sellerProfile?['establishedYear'] as int?,
      specialties:
          sellerProfile?['specialties'] != null
              ? List<String>.from(sellerProfile!['specialties'])
              : [],
      street: businessAddress?['street']?.toString(),
      city: businessAddress?['city']?.toString(),
      region: businessAddress?['region']?.toString(),
      phone: businessAddress?['phone']?.toString(),
      businessImages:
          sellerProfile?['businessImages'] != null
              ? (sellerProfile!['businessImages'] as List).map((img) {
                final imageUrl = img.toString();
                return _getFullImageUrl(imageUrl);
              }).toList()
              : [],
      instagram: socialMedia?['instagram']?.toString(),
      facebook: socialMedia?['facebook']?.toString(),
      telegram: socialMedia?['telegram']?.toString(),
      website: sellerProfile?['website']?.toString(),
      businessHours: businessHours,
      rating: (sellerProfile?['rating'] ?? 0.0).toDouble(),
      totalSales: (sellerProfile?['totalSales'] ?? 0) as int,
      isVerified: sellerProfile?['isVerified'] ?? false,
      verificationDate:
          sellerProfile?['verificationDate'] != null
              ? DateTime.parse(sellerProfile!['verificationDate'])
              : null,
      joinedMarketplaceAt:
          sellerProfile?['joinedMarketplaceAt'] != null
              ? DateTime.parse(sellerProfile!['joinedMarketplaceAt'])
              : json['createdAt'] != null
              ? DateTime.parse(json['createdAt'])
              : null,
      followerCount:
          sellerProfile?['followers'] != null
              ? (sellerProfile!['followers'] as List).length
              : 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'sellerProfile': {
        'businessName': businessName,
        'businessCategory': businessCategory,
        'businessDescription': businessDescription,
        'businessLicense': businessLicense,
        'establishedYear': establishedYear,
        'specialties': specialties,
        'businessAddress': {
          'street': street,
          'city': city,
          'region': region,
          'phone': phone,
        },
        'businessImages': businessImages,
        'socialMedia': {
          'instagram': instagram,
          'facebook': facebook,
          'telegram': telegram,
        },
        'website': website,
        'businessHours': businessHours,
        'rating': rating,
        'totalSales': totalSales,
        'isVerified': isVerified,
        'verificationDate': verificationDate?.toIso8601String(),
        'joinedMarketplaceAt': joinedMarketplaceAt?.toIso8601String(),
      },
    };
  }

  Seller copyWith({
    String? id,
    String? name,
    String? email,
    String? businessName,
    String? businessCategory,
    String? businessDescription,
    String? businessLicense,
    int? establishedYear,
    List<String>? specialties,
    String? street,
    String? city,
    String? region,
    String? phone,
    List<String>? businessImages,
    String? instagram,
    String? facebook,
    String? telegram,
    String? website,
    Map<String, Map<String, String>>? businessHours,
    double? rating,
    int? totalSales,
    bool? isVerified,
    DateTime? verificationDate,
    DateTime? joinedMarketplaceAt,
    int? followerCount,
  }) {
    return Seller(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      businessName: businessName ?? this.businessName,
      businessCategory: businessCategory ?? this.businessCategory,
      businessDescription: businessDescription ?? this.businessDescription,
      businessLicense: businessLicense ?? this.businessLicense,
      establishedYear: establishedYear ?? this.establishedYear,
      specialties: specialties ?? this.specialties,
      street: street ?? this.street,
      city: city ?? this.city,
      region: region ?? this.region,
      phone: phone ?? this.phone,
      businessImages: businessImages ?? this.businessImages,
      instagram: instagram ?? this.instagram,
      facebook: facebook ?? this.facebook,
      telegram: telegram ?? this.telegram,
      website: website ?? this.website,
      businessHours: businessHours ?? this.businessHours,
      rating: rating ?? this.rating,
      totalSales: totalSales ?? this.totalSales,
      isVerified: isVerified ?? this.isVerified,
      verificationDate: verificationDate ?? this.verificationDate,
      joinedMarketplaceAt: joinedMarketplaceAt ?? this.joinedMarketplaceAt,
      followerCount: followerCount ?? this.followerCount,
    );
  }

  // Helper getters for backward compatibility and convenience
  String get displayName => businessName;
  String? get location =>
      city != null && region != null ? '$city, $region' : city ?? region;
  String? get description => businessDescription;
  String? get photoUrl =>
      businessImages.isNotEmpty ? businessImages.first : null;
  List<String> get categories => [businessCategory];
}
