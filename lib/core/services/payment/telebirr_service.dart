import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zemen/core/utils/app_logger.dart';

enum TelebirrPayResult { success, failure, cancel, appNotInstalled }

/// Lightweight Telebirr helper that requests the server-side pre-order
/// (prepay id / pre-order token) and returns the raw data for a manual
/// integration via deep link (intent).
class TelebirrService {
  static final TelebirrService instance = TelebirrService._();
  TelebirrService._();

  final _logger = AppLogger.getModuleLogger('TelebirrService');
  final _supabase = Supabase.instance.client;

  /// Request a Telebirr pre-order from the backend and initiate payment via deep link.
  Future<TelebirrPayResult> processZemenPayment({
    required String orderId,
    required double amount,
    String? subject,
  }) async {
    try {
      final signData = await createPaymentRequest(
        orderId: orderId,
        amount: amount,
        subject: subject,
      );

      if (signData == null) {
        return TelebirrPayResult.failure;
      }

      _logger.i('Starting Telebirr payment via deep link with prepayId: ${signData['prepay_id']}');

      // Construct the rawRequest string
      // Format: appid=...&merch_code=...&nonce_str=...&prepay_id=...&timestamp=...&sign=...&sign_type=SHA256WithRSA
      final rawRequest = [
        'appid=${signData['appid']}',
        'merch_code=${signData['merch_code']}',
        'nonce_str=${signData['nonce_str']}',
        'prepay_id=${signData['prepay_id']}',
        'timestamp=${signData['timestamp']}',
        'sign=${signData['sign']}',
        'sign_type=SHA256WithRSA',
      ].join('&');

      // Telebirr deep link scheme for Super App
      // The whole rawRequest must be encoded as a query parameter
      final uri = Uri(
        scheme: 'telebirr',
        host: 'pay',
        queryParameters: {'rawRequest': rawRequest},
      );

      _logger.i('Launching Telebirr deep link: $uri');

      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        
        // Note: Deep link integration doesn't provide a direct callback like the SDK.
        // The app will rely on the webhook to update the payment status.
        // We return success to indicate the app was launched successfully.
        return TelebirrPayResult.success;
      } else {
        _logger.e('Telebirr app is not installed or cannot handle the deep link');
        return TelebirrPayResult.appNotInstalled;
      }
    } catch (e) {
      _logger.e('Error during Telebirr payment execution', error: e);
      return TelebirrPayResult.failure;
    }
  }

  /// Request a Telebirr pre-order from the backend.
  /// Returns the server response `data` map on success, otherwise throws an Exception.
  Future<Map<String, dynamic>?> createPaymentRequest({
    required String orderId,
    required double amount,
    String? subject,
  }) async {
    try {
      _logger.i('Requesting Telebirr pre-order for $orderId (\u007f$amount)');

      final response = await _supabase.functions.invoke(
        'telebirr-sign-request',
        body: {
          'orderId': orderId,
          'amount': amount.toStringAsFixed(2),
          'subject': subject ?? 'Zemen Payment',
        },
      );

      final responseData = response.data;
      if (response.status != 200 || responseData is! Map || responseData['success'] != true) {
        final errorMsg = responseData is Map ? responseData['error'] ?? 'Unknown error' : 'Server error ${response.status}';
        _logger.e('Failed to get Telebirr order details: $errorMsg');
        throw Exception(errorMsg);
      }

      final signData = Map<String, dynamic>.from(responseData['data'] as Map);
      return signData;
    } catch (e, st) {
      _logger.e('Error creating Telebirr pre-order', error: e, stackTrace: st);
      rethrow;
    }
  }
}