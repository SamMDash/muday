import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import 'package:zemen/features/profile/data/models/address_model.dart';
import 'package:zemen/core/error/api_exception.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';

class AddressService {
  static String get _addressesEndpoint => '${ApiConfig.apiUrl}/addresses';
  final Logger _logger = Logger();

  // Get all addresses for current user
  Future<List<AddressModel>> getAddresses() async {
    try {
      final token = await TokenStorage.getToken();

      if (token == null) {
        _logger.w('getAddresses: No authentication token found');
        throw ApiException('Not authenticated');
      }

      final response = await http.get(
        Uri.parse(_addressesEndpoint),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List addressesJson = data['addresses'] ?? data;
        return addressesJson
            .map((json) => AddressModel.fromJson(json))
            .toList();
      } else {
        _handleErrorResponse(response);
        throw ApiException('Failed to fetch addresses');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error fetching addresses: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  // Get address by ID
  Future<AddressModel> getAddressById(String addressId) async {
    try {
      final token = await TokenStorage.getToken();

      if (token == null) {
        _logger.w('getAddressById: No authentication token found');
        throw ApiException('Not authenticated');
      }

      final response = await http.get(
        Uri.parse('$_addressesEndpoint/$addressId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return AddressModel.fromJson(data['address'] ?? data);
      } else {
        _handleErrorResponse(response);
        throw ApiException('Failed to fetch address');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error fetching address: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  // Create new address
  Future<AddressModel> createAddress(AddressModel address) async {
    try {
      final token = await TokenStorage.getToken();

      if (token == null) {
        _logger.w('createAddress: No authentication token found');
        throw ApiException('Not authenticated');
      }

      final response = await http.post(
        Uri.parse(_addressesEndpoint),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(address.toJson()),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body);
        return AddressModel.fromJson(data['address'] ?? data);
      } else {
        _handleErrorResponse(response);
        throw ApiException('Failed to create address');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error creating address: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  // Update address
  Future<AddressModel> updateAddress(
    String addressId,
    AddressModel address,
  ) async {
    try {
      final token = await TokenStorage.getToken();

      if (token == null) {
        _logger.w('updateAddress: No authentication token found');
        throw ApiException('Not authenticated');
      }

      final response = await http.put(
        Uri.parse('$_addressesEndpoint/$addressId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(address.toJson()),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return AddressModel.fromJson(data['address'] ?? data);
      } else {
        _handleErrorResponse(response);
        throw ApiException('Failed to update address');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error updating address: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  // Delete address
  Future<void> deleteAddress(String addressId) async {
    try {
      final token = await TokenStorage.getToken();

      if (token == null) {
        _logger.w('deleteAddress: No authentication token found');
        throw ApiException('Not authenticated');
      }

      final response = await http.delete(
        Uri.parse('$_addressesEndpoint/$addressId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        _handleErrorResponse(response);
        throw ApiException('Failed to delete address');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error deleting address: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  // Set default address
  Future<AddressModel> setDefaultAddress(String addressId) async {
    try {
      final token = await TokenStorage.getToken();

      if (token == null) {
        _logger.w('setDefaultAddress: No authentication token found');
        throw ApiException('Not authenticated');
      }

      final response = await http.put(
        Uri.parse('$_addressesEndpoint/$addressId/default'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return AddressModel.fromJson(data['address'] ?? data);
      } else {
        _handleErrorResponse(response);
        throw ApiException('Failed to set default address');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error setting default address: $e');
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
