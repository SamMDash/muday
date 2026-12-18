import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/features/profile/data/models/payment_method_model.dart';
import 'package:zemen/core/error/api_exception.dart';
import 'package:zemen/core/utils/app_logger.dart';

final logger = AppLogger.getModuleLogger('PaymentMethodService');

class PaymentMethodService {
  final SupabaseClient _client;

  PaymentMethodService({SupabaseClient? client}) : _client = client ?? Supabase.instance.client;

  // Get all payment methods for current user
  Future<List<PaymentMethodModel>> getPaymentMethods() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw ApiException('Not authenticated');

      final response = await _client
          .from('payment_methods')
          .select()
          .eq('user_id', user.id)
          .order('is_default', ascending: false);

      final List<dynamic> data = response;
      return data.map((json) => PaymentMethodModel.fromJson(json)).toList();
    } catch (e) {
      logger.e('Error fetching payment methods from Supabase: $e');
      throw ApiException('Failed to fetch payment methods');
    }
  }

  // Get payment method by ID
  Future<PaymentMethodModel> getPaymentMethodById(String methodId) async {
    try {
      final response = await _client.from('payment_methods').select().eq('id', methodId).single();
      return PaymentMethodModel.fromJson(response);
    } catch (e) {
      logger.e('Error fetching payment method from Supabase: $e');
      throw ApiException('Failed to fetch payment method');
    }
  }

  // Create new payment method
  Future<PaymentMethodModel> createPaymentMethod(PaymentMethodModel method) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw ApiException('Not authenticated');

      final methodData = {
        'user_id': user.id,
        'type': method.type,
        'cardholder_name': method.cardholderName,
        'card_number': method.cardNumber,
        'expiry_month': method.expiryMonth,
        'expiry_year': method.expiryYear,
        'card_brand': method.cardBrand,
        'bank_name': method.bankName,
        'account_number': method.accountNumber,
        'is_default': method.isDefault,
      };

      if (method.isDefault) {
        await _client.from('payment_methods').update({'is_default': false}).eq('user_id', user.id);
      }

      final response = await _client.from('payment_methods').insert(methodData).select().single();
      return PaymentMethodModel.fromJson(response);
    } catch (e) {
      logger.e('Error creating payment method in Supabase: $e');
      throw ApiException('Failed to create payment method');
    }
  }

  // Update payment method
  Future<PaymentMethodModel> updatePaymentMethod(
    String methodId,
    PaymentMethodModel method,
  ) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw ApiException('Not authenticated');

      final methodData = {
        'type': method.type,
        'cardholder_name': method.cardholderName,
        'card_number': method.cardNumber,
        'expiry_month': method.expiryMonth,
        'expiry_year': method.expiryYear,
        'card_brand': method.cardBrand,
        'bank_name': method.bankName,
        'account_number': method.accountNumber,
        'is_default': method.isDefault,
      };

      if (method.isDefault) {
        await _client.from('payment_methods').update({'is_default': false}).eq('user_id', user.id);
      }

      final response = await _client.from('payment_methods').update(methodData).eq('id', methodId).select().single();
      return PaymentMethodModel.fromJson(response);
    } catch (e) {
      logger.e('Error updating payment method in Supabase: $e');
      throw ApiException('Failed to update payment method');
    }
  }

  // Delete payment method
  Future<void> deletePaymentMethod(String methodId) async {
    try {
      await _client.from('payment_methods').delete().eq('id', methodId);
    } catch (e) {
      logger.e('Error deleting payment method from Supabase: $e');
      throw ApiException('Failed to delete payment method');
    }
  }

  // Set default payment method
  Future<PaymentMethodModel> setDefaultPaymentMethod(String methodId) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw ApiException('Not authenticated');

      await _client.from('payment_methods').update({'is_default': false}).eq('user_id', user.id);
      final response = await _client.from('payment_methods').update({'is_default': true}).eq('id', methodId).select().single();
      
      return PaymentMethodModel.fromJson(response);
    } catch (e) {
      logger.e('Error setting default payment method in Supabase: $e');
      throw ApiException('Failed to set default payment method');
    }
  }
}
