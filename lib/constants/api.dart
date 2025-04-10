import 'package:zemen/constants/config.dart';

/// API Constants for the application
class ApiConstants {
  /// Base URL for API requests
  static String get baseUrl => ApiConfig.apiUrl;

  /// Authentication endpoints
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String refreshToken = '/auth/refresh';
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';

  /// User endpoints
  static const String users = '/users';
  static const String profile = '/users/profile';

  /// Product endpoints
  static const String products = '/products';
  static const String productDetails = '/products/{id}';
  static const String productReviews = '/reviews/product/{id}';
  static const String productSearch = '/products/search';

  /// Cart endpoints
  static const String cart = '/cart';
  static const String cartItems = '/cart/items';

  /// Wishlist endpoints
  static const String wishlist = '/wishlist';
  
  /// Order endpoints
  static const String orders = '/orders';
  static const String orderDetails = '/orders/{id}';
  
  /// Payment endpoints
  static const String paymentIntent = '/payment/create-payment-intent';
  static const String paymentMethods = '/payment/methods';
}