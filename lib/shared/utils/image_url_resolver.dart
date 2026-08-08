import 'package:zemen/app/config/config.dart';

String normalizeImageUrlForDisplay(String rawUrl) {
  final trimmed = rawUrl.trim();
  if (trimmed.isEmpty) return trimmed;

  if (trimmed.startsWith('data:') || trimmed.startsWith('blob:')) {
    return trimmed;
  }

  // If it's already a full URL (from Cloudinary or elsewhere), return it
  if (trimmed.startsWith('http')) {
    return trimmed;
  }

  // For a clean Cloudinary-only implementation, we assume every relative path or ID
  // stored in the database is a Cloudinary public ID.
  if (CloudinaryConfig.cloudName.isNotEmpty) {
    // We remove the Supabase specific path prefixes if they exist (clean slate)
    final cleanPath = trimmed
        .replaceFirst('avatars/', '')
        .replaceFirst('product-images/', '');

    return '${CloudinaryConfig.baseUrl}/$cleanPath';
  }

  return trimmed;
}

String? _stringValue(dynamic value) {
  if (value == null) return null;
  final stringValue = value.toString().trim();
  return stringValue.isEmpty ? null : stringValue;
}

String? resolveSellerImageUrl(
  Map<String, dynamic>? json, {
  Map<String, dynamic>? profile,
}) {
  final candidateKeys = [
    'photo_url',
    'photoUrl',
    'avatar_url',
    'avatarUrl',
    'image_url',
    'imageUrl',
    'profile_image_url',
    'profileImageUrl',
    'logo_url',
    'logoUrl',
    'profileImage',
    'profile_image',
  ];

  for (final key in candidateKeys) {
    final value = _stringValue(json?[key] ?? profile?[key]);
    if (value != null) {
      return normalizeImageUrlForDisplay(value);
    }
  }

  return null;
}

List<String> resolveSellerImageList(
  Map<String, dynamic>? json, {
  Map<String, dynamic>? profile,
}) {
  final rawImages = <dynamic>[];

  if (json != null) {
    if (json['businessImages'] is List) {
      rawImages.addAll(json['businessImages']);
    }
    if (json['business_images'] is List) {
      rawImages.addAll(json['business_images']);
    }
    if (json['images'] is List) {
      rawImages.addAll(json['images']);
    }
  }

  if (profile != null) {
    if (profile['businessImages'] is List) {
      rawImages.addAll(profile['businessImages']);
    }
    if (profile['business_images'] is List) {
      rawImages.addAll(profile['business_images']);
    }
    if (profile['images'] is List) {
      rawImages.addAll(profile['images']);
    }
  }

  return rawImages
      .map((img) => _stringValue(img))
      .whereType<String>()
      .map(normalizeImageUrlForDisplay)
      .where((img) => img.isNotEmpty)
      .toList();
}
