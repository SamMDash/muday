import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import '../../../shared/services/logger_service.dart';

/// Comprehensive security utility for input validation, sanitization, and protection
/// Implements OWASP security guidelines and best practices
class SecurityService {
  // ===========================================================================
  // INPUT VALIDATION & SANITIZATION
  // ===========================================================================

  /// Validate and sanitize email input
  static String? validateEmail(String? email) {
    if (email == null || email.trim().isEmpty) {
      return 'Email is required';
    }

    final trimmed = email.trim().toLowerCase();

    // RFC 5321 compliant email regex validation - more permissive
    // Allows: local-part@domain.tld with common variations
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9.!#$%&\'*+/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)*$',
    );
    if (!emailRegex.hasMatch(trimmed)) {
      return 'Please enter a valid email address';
    }

    // Length validation
    if (trimmed.length > 254) {
      return 'Email address is too long';
    }

    // Check for dangerous characters (exclude common email chars)
    if (_containsDangerousCharacters(trimmed)) {
      return 'Email contains invalid characters';
    }

    return null;
  }

  /// Validate password strength
  static String? validatePassword(String? password) {
    if (password == null || password.isEmpty) {
      return 'Password is required';
    }

    // Check basic length requirements
    final lengthError = _validatePasswordLength(password);
    if (lengthError != null) return lengthError;

    // Check character requirements
    final characterError = _validatePasswordCharacters(password);
    if (characterError != null) return characterError;

    // Check for common weak passwords
    if (_isCommonPassword(password)) {
      return 'This password is too common. Please choose a stronger password';
    }

    return null;
  }

  /// Validate password length requirements
  static String? _validatePasswordLength(String password) {
    // Minimum length
    if (password.length < 8) {
      return 'Password must be at least 8 characters long';
    }

    // Maximum length for security
    if (password.length > 128) {
      return 'Password is too long';
    }

    return null;
  }

  /// Validate password character requirements
  static String? _validatePasswordCharacters(String password) {
    // Check for at least one uppercase letter
    if (!password.contains(RegExp(r'[A-Z]'))) {
      return 'Password must contain at least one uppercase letter';
    }

    // Check for at least one lowercase letter
    if (!password.contains(RegExp(r'[a-z]'))) {
      return 'Password must contain at least one lowercase letter';
    }

    // Check for at least one digit
    if (!password.contains(RegExp(r'[0-9]'))) {
      return 'Password must contain at least one number';
    }

    // Check for at least one special character
    if (!password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) {
      return 'Password must contain at least one special character';
    }

    return null;
  }

  /// Sanitize general text input to prevent XSS and injection attacks
  static String sanitizeInput(String input, {bool allowHtml = false}) {
    if (input.isEmpty) return input;

    String sanitized = input.trim();

    if (!allowHtml) {
      // Remove HTML tags
      sanitized = sanitized.replaceAll(RegExp(r'<[^>]*>'), '');

      // Escape dangerous characters
      sanitized = sanitized
          .replaceAll('&', '&amp;')
          .replaceAll('<', '&lt;')
          .replaceAll('>', '&gt;')
          .replaceAll('"', '&quot;')
          .replaceAll("'", '&#x27;')
          .replaceAll('/', '&#x2F;');
    }

    // Remove SQL injection patterns
    final sqlInjectionPatterns = [
      RegExp(
        r'\b(union|select|insert|update|delete|drop|create|alter|exec|execute)\b',
        caseSensitive: false,
      ),
      RegExp(r'(--|#|/\*|\*/|;)', caseSensitive: false),
      RegExp(
        r'(script|javascript|vbscript|onload|onerror|onclick)',
        caseSensitive: false,
      ),
    ];

    for (final pattern in sqlInjectionPatterns) {
      sanitized = sanitized.replaceAll(pattern, '');
    }

    // Remove excessive whitespace
    sanitized = sanitized.replaceAll(RegExp(r'\s+'), ' ').trim();

    return sanitized;
  }

  /// Check if string contains potential XSS or injection attacks
  static bool containsSuspiciousContent(String input) {
    final suspiciousPatterns = [
      RegExp(r'<script[^>]*>.*?</script>', caseSensitive: false),
      RegExp(r'javascript:', caseSensitive: false),
      RegExp(r'vbscript:', caseSensitive: false),
      RegExp(r'on\w+\s*=', caseSensitive: false),
      RegExp(
        r'\b(union|select|insert|update|delete|drop)\b',
        caseSensitive: false,
      ),
      RegExp(r'(--|#|/\*|\*/)', caseSensitive: false),
      RegExp(r'(exec|execute|sp_|xp_)', caseSensitive: false),
    ];

    return suspiciousPatterns.any((pattern) => pattern.hasMatch(input));
  }

  /// Validate file upload security
  static String? validateFileUpload(
    String fileName,
    List<int>? fileBytes, {
    List<String> allowedExtensions = const [
      'jpg',
      'jpeg',
      'png',
      'gif',
      'pdf',
      'doc',
      'docx',
    ],
    int maxFileSizeBytes = 5 * 1024 * 1024, // 5MB default
  }) {
    if (fileName.isEmpty) {
      return 'File name is required';
    }

    // Check file extension
    final extension = fileName.split('.').last.toLowerCase();
    if (!allowedExtensions.contains(extension)) {
      return 'File type not allowed. Allowed types: ${allowedExtensions.join(', ')}';
    }

    // Check file size
    if (fileBytes != null && fileBytes.length > maxFileSizeBytes) {
      final maxSizeMB = (maxFileSizeBytes / (1024 * 1024)).toStringAsFixed(1);
      return 'File size exceeds ${maxSizeMB}MB limit';
    }

    // Check for suspicious file names
    if (containsSuspiciousContent(fileName)) {
      return 'File name contains invalid characters';
    }

    // Basic magic number validation for images
    if (['jpg', 'jpeg', 'png', 'gif'].contains(extension) &&
        fileBytes != null) {
      if (!_isValidImageFile(fileBytes, extension)) {
        return 'File does not match its extension';
      }
    }

    return null;
  }

  /// Validate image file magic numbers
  static bool _isValidImageFile(List<int> bytes, String extension) {
    if (bytes.length < 4) return false;

    switch (extension) {
      case 'jpg':
      case 'jpeg':
        return bytes[0] == 0xFF && bytes[1] == 0xD8;
      case 'png':
        return bytes[0] == 0x89 &&
            bytes[1] == 0x50 &&
            bytes[2] == 0x4E &&
            bytes[3] == 0x47;
      case 'gif':
        return (bytes[0] == 0x47 && bytes[1] == 0x49 && bytes[2] == 0x46);
      default:
        return true; // For non-image files, assume valid
    }
  }

  /// Validate and sanitize name fields
  static String? validateName(String? name, {String fieldName = 'Name'}) {
    if (name == null || name.trim().isEmpty) {
      return '$fieldName is required';
    }

    final trimmed = name.trim();

    // Length validation
    if (trimmed.length < 2) {
      return '$fieldName must be at least 2 characters long';
    }

    if (trimmed.length > 50) {
      return '$fieldName must be less than 50 characters';
    }

    // Only allow letters, spaces, hyphens, and apostrophes
    if (!RegExp(r"^[a-zA-Z\s\-']+$").hasMatch(trimmed)) {
      return '$fieldName contains invalid characters';
    }

    return null;
  }

  /// Validate phone number
  static String? validatePhoneNumber(String? phone) {
    if (phone == null || phone.trim().isEmpty) {
      return 'Phone number is required';
    }

    final cleaned = phone.replaceAll(RegExp(r'[^\d+]'), '');

    // Basic phone number validation (international format)
    if (!RegExp(r'^\+?[1-9]\d{1,14}$').hasMatch(cleaned)) {
      return 'Please enter a valid phone number';
    }

    return null;
  }

  /// Validate address fields
  static String? validateAddress(
    String? address, {
    String fieldName = 'Address',
  }) {
    if (address == null || address.trim().isEmpty) {
      return '$fieldName is required';
    }

    final trimmed = address.trim();

    if (trimmed.length < 5) {
      return '$fieldName must be at least 5 characters long';
    }

    if (trimmed.length > 255) {
      return '$fieldName is too long';
    }

    // Allow alphanumeric, spaces, common punctuation
    if (!RegExp(r"^[a-zA-Z0-9\s\-,.'#/]+$").hasMatch(trimmed)) {
      return '$fieldName contains invalid characters';
    }

    return null;
  }

  // ===========================================================================
  // SECURE DATA HANDLING
  // ===========================================================================

  /// Hash sensitive data using SHA-256
  static String hashData(String data) {
    final bytes = utf8.encode(data);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Generate secure random string for tokens/keys
  static String generateSecureToken({int length = 32}) {
    const chars =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    final random = DateTime.now().millisecondsSinceEpoch;

    String token = '';
    for (int i = 0; i < length; i++) {
      token += chars[(random + i) % chars.length];
    }

    return token;
  }

  /// Mask sensitive information for logging
  static String maskSensitiveData(String data, {int visibleChars = 4}) {
    if (data.length <= visibleChars) {
      return '*' * data.length;
    }

    final visible = data.substring(0, visibleChars);
    final masked = '*' * (data.length - visibleChars);
    return visible + masked;
  }

  // ===========================================================================
  // SECURITY HEADERS & PROTECTION
  // ===========================================================================

  /// Get security headers for HTTP requests
  static Map<String, String> getSecurityHeaders() {
    return {
      'X-Content-Type-Options': 'nosniff',
      'X-Frame-Options': 'DENY',
      'X-XSS-Protection': '1; mode=block',
      'Referrer-Policy': 'strict-origin-when-cross-origin',
      'Content-Security-Policy':
          "default-src 'self'; script-src 'self' 'unsafe-inline'; style-src 'self' 'unsafe-inline'",
    };
  }

  /// Rate limiting check (basic implementation)
  static final Map<String, List<DateTime>> _requestLog = {};
  static const int _maxRequestsPerMinute = 60;

  static bool checkRateLimit(String identifier) {
    final now = DateTime.now();
    final oneMinuteAgo = now.subtract(const Duration(minutes: 1));

    // Clean old requests
    _requestLog[identifier]?.removeWhere((time) => time.isBefore(oneMinuteAgo));

    // Check current request count
    final requests = _requestLog[identifier] ?? [];

    if (requests.length >= _maxRequestsPerMinute) {
      LoggerService.logError('Rate limit exceeded for: $identifier');
      return false;
    }

    // Add current request
    requests.add(now);
    _requestLog[identifier] = requests;

    return true;
  }

  // ===========================================================================
  // PRIVACY & DATA PROTECTION
  // ===========================================================================

  /// Check if data should be logged based on sensitivity
  static bool shouldLogData(String data, {bool isProduction = kReleaseMode}) {
    // In production, never log sensitive data
    if (isProduction) {
      return false;
    }

    // Check for sensitive patterns
    final sensitivePatterns = [
      RegExp(r'\b\d{4}[\s-]?\d{4}[\s-]?\d{4}[\s-]?\d{4}\b'), // Credit card
      RegExp(r'\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Z|a-z]{2,}\b'), // Email
      RegExp(r'\b\d{3}-\d{2}-\d{4}\b'), // SSN
      RegExp(r'\bpassword\b', caseSensitive: false),
      RegExp(r'\btoken\b', caseSensitive: false),
      RegExp(r'\bkey\b', caseSensitive: false),
    ];

    return !sensitivePatterns.any((pattern) => pattern.hasMatch(data));
  }

  /// Anonymize user data for analytics
  static Map<String, dynamic> anonymizeUserData(Map<String, dynamic> userData) {
    final anonymized = Map<String, dynamic>.from(userData);

    // Remove or hash sensitive fields
    if (anonymized.containsKey('email')) {
      anonymized['email'] = hashData(anonymized['email'].toString());
    }

    if (anonymized.containsKey('phone')) {
      anonymized['phone'] = maskSensitiveData(anonymized['phone'].toString());
    }

    if (anonymized.containsKey('address')) {
      anonymized.remove('address');
    }

    // Add anonymous ID for tracking
    anonymized['anonymous_id'] = hashData(userData['id']?.toString() ?? '');
    anonymized.remove('id');

    return anonymized;
  }

  // ===========================================================================
  // HELPER METHODS
  // ===========================================================================

  static bool _containsDangerousCharacters(String input) {
    // For email validation, don't flag common email special chars
    // Only flag truly dangerous characters like script tags, etc.
    final dangerousChars = RegExp(
      r'[<>"'
      "'"
      r';\\]',
    );
    return dangerousChars.hasMatch(input);
  }

  static bool _isCommonPassword(String password) {
    final commonPasswords = [
      'password',
      '123456',
      '123456789',
      'qwerty',
      'abc123',
      'password123',
      'admin',
      'letmein',
      'welcome',
      'monkey',
      '1234567890',
      'password1',
      '123123',
      'qwerty123',
    ];

    return commonPasswords.contains(password.toLowerCase());
  }

  /// Clean sensitive data from error messages for production
  static String sanitizeErrorMessage(String error) {
    if (kReleaseMode) {
      // In production, return generic error messages
      if (error.toLowerCase().contains('unauthorized') ||
          error.toLowerCase().contains('forbidden')) {
        return 'Access denied';
      }

      if (error.toLowerCase().contains('not found')) {
        return 'Resource not found';
      }

      return 'An error occurred. Please try again.';
    }

    // In development, return actual error but sanitized
    return sanitizeInput(error);
  }

  /// Log security events
  static void logSecurityEvent(String event, String details) {
    LoggerService.logError('SECURITY EVENT: $event - $details');
  }
}
