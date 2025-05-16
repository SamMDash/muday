/// Constants related to API configuration and endpoints
class ApiConstants {
  // Base URL for API calls
  static const String baseUrl = 'https://api.zemen.com'; // Replace with your actual API base URL
  
  // API endpoints
  static const String loginEndpoint = '/api/users/login';
  static const String registerEndpoint = '/api/users/register';
  static const String productsEndpoint = '/api/products';
  static const String ordersEndpoint = '/api/orders';
  static const String profileEndpoint = '/api/users/profile';
  
  // Timeout durations
  static const int connectionTimeout = 30000; // milliseconds
  static const int receiveTimeout = 30000; // milliseconds
  
  // Pagination defaults
  static const int defaultPageSize = 10;
  
  // Cache durations
  static const int productCacheDuration = 3600; // seconds (1 hour)
}