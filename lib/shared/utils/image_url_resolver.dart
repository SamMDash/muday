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
