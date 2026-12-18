import 'dart:convert';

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
  Set<String> excludeKeys = const {},
}) {
  final rawImages = <dynamic>[];

  void addImageValue(dynamic value) {
    if (value is List) {
      rawImages.addAll(value);
      return;
    }
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.startsWith('[') && trimmed.endsWith(']')) {
        try {
          final decoded = jsonDecode(trimmed);
          if (decoded is List) {
            rawImages.addAll(decoded);
            return;
          }
        } on FormatException {
          // Treat malformed serialized values as a single image path.
        }
      }
      if (trimmed.isNotEmpty) rawImages.add(trimmed);
    }
  }

  const imageKeys = [
    'businessImages',
    'business_images',
    'images',
    'logo_url',
    'logoUrl',
    'photo_url',
    'photoUrl',
    'avatar_url',
    'avatarUrl',
    'profile_image_url',
    'profileImageUrl',
  ];

  if (json != null) {
    for (final key in imageKeys) {
      if (!excludeKeys.contains(key)) addImageValue(json[key]);
    }
  }

  if (profile != null) {
    for (final key in imageKeys) {
      if (!excludeKeys.contains(key)) addImageValue(profile[key]);
    }
  }

  return rawImages
      .map((img) => _stringValue(img))
      .whereType<String>()
      .map(normalizeImageUrlForDisplay)
      .where((img) => img.isNotEmpty)
      .toSet() // Preserve order while dropping duplicate URLs across keys.
      .toList();
}
