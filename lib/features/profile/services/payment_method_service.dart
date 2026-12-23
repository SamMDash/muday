import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/features/profile/data/models/payment_method_model.dart';
import 'package:zemen/core/error/api_exception.dart';
import 'package:zemen/core/utils/app_logger.dart';

final logger = AppLogger.getModuleLogger('PaymentMethodService');

/// Payment instruments intentionally remain server-only. This service never
/// persists card/bank metadata in the general-purpose SQLite entity store.
class PaymentMethodService {
  final SupabaseClient _client;

  PaymentMethodService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  String _requireUserId() {
    final user = _client.auth.currentUser;
    if (user == null || _client.auth.currentSession == null) {
      throw ApiException('Not authenticated');
    }
    return user.id;
  }

  Future<List<PaymentMethodModel>> getPaymentMethods() async {
    final userId = _requireUserId();
    try {
      final response = await _client
          .from('payment_methods')
          .select()
          .eq('user_id', userId)
          .order('is_default', ascending: false);
      if (_client.auth.currentUser?.id != userId) return const [];
      return (response as List)
          .map((json) => PaymentMethodModel.fromJson(
                Map<String, dynamic>.from(json as Map),
              ))
          .toList();
    } catch (e) {
      logger.e('Error fetching payment methods from Supabase: $e');
      if (e is ApiException) rethrow;
      throw ApiException('Failed to fetch payment methods');
    }
  }

  Future<PaymentMethodModel> getPaymentMethodById(String methodId) async {
    final userId = _requireUserId();
    try {
      final response = await _client
          .from('payment_methods')
          .select()
          .eq('id', methodId)
          .eq('user_id', userId)
          .single();
      if (_client.auth.currentUser?.id != userId) {
        throw ApiException('Account changed');
      }
      return PaymentMethodModel.fromJson(response);
    } catch (e) {
      logger.e('Error fetching payment method from Supabase: $e');
      if (e is ApiException) rethrow;
      throw ApiException('Failed to fetch payment method');
    }
  }

  Map<String, dynamic> _paymentMethodPayload(
    PaymentMethodModel method,
  ) => {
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

  Future<PaymentMethodModel> createPaymentMethod(
    PaymentMethodModel method,
  ) async {
    final userId = _requireUserId();
    try {
      if (method.isDefault) {
        await _client
            .from('payment_methods')
            .update({'is_default': false})
            .eq('user_id', userId);
      }
      final response = await _client
          .from('payment_methods')
          .insert({
            'user_id': userId,
            ..._paymentMethodPayload(method),
          })
          .select()
          .single();
      if (_client.auth.currentUser?.id != userId) {
        throw ApiException('Account changed');
      }
      return PaymentMethodModel.fromJson(response);
    } catch (e) {
      logger.e('Error creating payment method in Supabase: $e');
      if (e is ApiException) rethrow;
      throw ApiException('Failed to create payment method');
    }
  }

  Future<PaymentMethodModel> updatePaymentMethod(
    String methodId,
    PaymentMethodModel method,
  ) async {
    final userId = _requireUserId();
    try {
      if (method.isDefault) {
        await _client
            .from('payment_methods')
            .update({'is_default': false})
            .eq('user_id', userId);
      }
      final response = await _client
          .from('payment_methods')
          .update(_paymentMethodPayload(method))
          .eq('id', methodId)
          .eq('user_id', userId)
          .select()
          .single();
      if (_client.auth.currentUser?.id != userId) {
        throw ApiException('Account changed');
      }
      return PaymentMethodModel.fromJson(response);
    } catch (e) {
      logger.e('Error updating payment method in Supabase: $e');
      if (e is ApiException) rethrow;
      throw ApiException('Failed to update payment method');
    }
  }

  Future<void> deletePaymentMethod(String methodId) async {
    final userId = _requireUserId();
    try {
      await _client
          .from('payment_methods')
          .delete()
          .eq('id', methodId)
          .eq('user_id', userId);
    } catch (e) {
      logger.e('Error deleting payment method from Supabase: $e');
      if (e is ApiException) rethrow;
      throw ApiException('Failed to delete payment method');
    }
  }

  Future<PaymentMethodModel> setDefaultPaymentMethod(
    String methodId,
  ) async {
    final userId = _requireUserId();
    try {
      await _client
          .from('payment_methods')
          .update({'is_default': false})
          .eq('user_id', userId);
      final response = await _client
          .from('payment_methods')
          .update({'is_default': true})
          .eq('id', methodId)
          .eq('user_id', userId)
          .select()
          .single();
      if (_client.auth.currentUser?.id != userId) {
        throw ApiException('Account changed');
      }
      return PaymentMethodModel.fromJson(response);
    } catch (e) {
      logger.e('Error setting default payment method in Supabase: $e');
      if (e is ApiException) rethrow;
      throw ApiException('Failed to set default payment method');
    }
  }
}
