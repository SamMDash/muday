import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import 'package:zemen/features/profile/data/models/payment_method_model.dart';
import 'package:zemen/core/error/api_exception.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';

class PaymentMethodService {
  static String get _paymentMethodsEndpoint =>
      '${ApiConfig.apiUrl}/payment-methods';
  final Logger _logger = Logger();

  // Get all payment methods for current user
  Future<List<PaymentMethodModel>> getPaymentMethods() async {
    try {
      final token = await TokenStorage.getToken();

      if (token == null) {
        _logger.w('getPaymentMethods: No authentication token found');
        throw ApiException('Not authenticated');
      }

      final response = await http.get(
        Uri.parse(_paymentMethodsEndpoint),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List methodsJson = data['paymentMethods'] ?? data;
        return methodsJson
            .map((json) => PaymentMethodModel.fromJson(json))
            .toList();
      } else {
        _handleErrorResponse(response);
        throw ApiException('Failed to fetch payment methods');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error fetching payment methods: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  // Get payment method by ID
  Future<PaymentMethodModel> getPaymentMethodById(String methodId) async {
    try {
      final token = await TokenStorage.getToken();

      if (token == null) {
        _logger.w('getPaymentMethodById: No authentication token found');
        throw ApiException('Not authenticated');
      }

      final response = await http.get(
        Uri.parse('$_paymentMethodsEndpoint/$methodId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return PaymentMethodModel.fromJson(data['paymentMethod'] ?? data);
      } else {
        _handleErrorResponse(response);
        throw ApiException('Failed to fetch payment method');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error fetching payment method: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  // Create new payment method
  Future<PaymentMethodModel> createPaymentMethod(
    PaymentMethodModel method,
  ) async {
    try {
      final token = await TokenStorage.getToken();

      if (token == null) {
        _logger.w('createPaymentMethod: No authentication token found');
        throw ApiException('Not authenticated');
      }

      final response = await http.post(
        Uri.parse(_paymentMethodsEndpoint),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(method.toJson()),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body);
        return PaymentMethodModel.fromJson(data['paymentMethod'] ?? data);
      } else {
        _handleErrorResponse(response);
        throw ApiException('Failed to create payment method');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error creating payment method: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  // Update payment method
  Future<PaymentMethodModel> updatePaymentMethod(
    String methodId,
    PaymentMethodModel method,
  ) async {
    try {
      final token = await TokenStorage.getToken();

      if (token == null) {
        _logger.w('updatePaymentMethod: No authentication token found');
        throw ApiException('Not authenticated');
      }

      final response = await http.put(
        Uri.parse('$_paymentMethodsEndpoint/$methodId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(method.toJson()),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return PaymentMethodModel.fromJson(data['paymentMethod'] ?? data);
      } else {
        _handleErrorResponse(response);
        throw ApiException('Failed to update payment method');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error updating payment method: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  // Delete payment method
  Future<void> deletePaymentMethod(String methodId) async {
    try {
      final token = await TokenStorage.getToken();

      if (token == null) {
        _logger.w('deletePaymentMethod: No authentication token found');
        throw ApiException('Not authenticated');
      }

      final response = await http.delete(
        Uri.parse('$_paymentMethodsEndpoint/$methodId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        _handleErrorResponse(response);
        throw ApiException('Failed to delete payment method');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error deleting payment method: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  // Set default payment method
  Future<PaymentMethodModel> setDefaultPaymentMethod(String methodId) async {
    try {
      final token = await TokenStorage.getToken();

      if (token == null) {
        _logger.w('setDefaultPaymentMethod: No authentication token found');
        throw ApiException('Not authenticated');
      }

      final response = await http.put(
        Uri.parse('$_paymentMethodsEndpoint/$methodId/default'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return PaymentMethodModel.fromJson(data['paymentMethod'] ?? data);
      } else {
        _handleErrorResponse(response);
        throw ApiException('Failed to set default payment method');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error setting default payment method: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  void _handleErrorResponse(http.Response response) {
    try {
      final errorData = jsonDecode(response.body);
      final message = errorData['message'] ?? 'Unknown error occurred';
      _logger.w('API Error: $message (Status: ${response.statusCode})');
      throw ApiException(message);
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.w('Failed to parse error response: ${response.body}');
      throw ApiException('Request failed with status ${response.statusCode}');
    }
  }
}
