import 'package:zemen/app/config/config.dart';

const Set<String> _knownImageFolders = {
  'products',
  'uploads',
  'sellers',
  'categories',
  'thumbnails',
  'images',
};

String normalizeImageUrlForDisplay(String rawUrl) {
  final trimmed = rawUrl.trim();
  if (trimmed.isEmpty) return trimmed;

  if (trimmed.startsWith('data:') || trimmed.startsWith('blob:')) {
    return trimmed;
  }

  String candidate = trimmed;
  if (!candidate.startsWith('http://') &&
      !candidate.startsWith('https://') &&
      candidate.contains('.') &&
      candidate.contains('/')) {
    candidate = 'https://$candidate';
  }

  final parsedUri = Uri.tryParse(candidate);
  if (parsedUri != null && parsedUri.hasScheme && parsedUri.host.isNotEmpty) {
    if (_isObjectStorageHost(parsedUri.host)) {
      final objectKey = _extractObjectKey(parsedUri);
      if (objectKey.isNotEmpty) {
        return '${ApiConfig.apiUrl}/images/proxy?key=${Uri.encodeQueryComponent(objectKey)}';
      }
    }
    return candidate;
  }

  if (candidate.startsWith('/uploads/') || candidate.startsWith('uploads/')) {
    final normalizedPath =
        candidate.startsWith('/') ? candidate : '/$candidate';
    return '${ApiConfig.baseUrl}$normalizedPath';
  }

  if (candidate.startsWith('/')) {
    return '${ApiConfig.baseUrl}$candidate';
  }

  return '${ApiConfig.apiUrl}/images/proxy?key=${Uri.encodeQueryComponent(candidate)}';
}

bool _isObjectStorageHost(String host) {
  final lowerHost = host.toLowerCase();
  return lowerHost.contains('idrivee2.com') ||
      lowerHost.contains('amazonaws.com');
}

String _extractObjectKey(Uri uri) {
  final segments =
      uri.pathSegments.where((segment) => segment.isNotEmpty).toList();
  if (segments.isEmpty) {
    return '';
  }

  if (segments.length > 1 &&
      !_knownImageFolders.contains(segments.first.toLowerCase())) {
    return segments.sublist(1).join('/');
  }

  return segments.join('/');
}
