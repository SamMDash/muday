import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/cart_provider.dart';
import '../../data/models/discount.dart';
import 'package:zemen/shared/widgets/price_display.dart';
import 'package:zemen/core/design/app_design_system.dart';

/// Widget for entering and applying discount coupons
class CouponInputWidget extends ConsumerStatefulWidget {
  const CouponInputWidget({super.key});

  @override
  ConsumerState<CouponInputWidget> createState() => _CouponInputWidgetState();
}

class _CouponInputWidgetState extends ConsumerState<CouponInputWidget> {
  final TextEditingController _couponController = TextEditingController();
  bool _isValidating = false;
  String? _errorMessage;
  String? _successMessage;

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cartState = ref.watch(cartProviderNotifier);
    final hasAppliedDiscount = cartState.appliedDiscount != null;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Icon(
                hasAppliedDiscount ? Icons.local_offer : Icons.card_giftcard,
                size: 20,
                color: hasAppliedDiscount ? Colors.green : Colors.grey[600],
              ),
              const SizedBox(width: 8),
              Text(
                hasAppliedDiscount ? 'Coupon Applied' : 'Have a coupon?',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[800],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Applied discount display
          if (hasAppliedDiscount) ...[
            _buildAppliedDiscount(cartState.appliedDiscount!),
          ] else ...[
            // Coupon input form
            _buildCouponInputForm(),
          ],

          // Status messages
          if (_errorMessage != null) ...[
            const SizedBox(height: 8),
            _buildStatusMessage(_errorMessage!, isError: true),
          ],

          if (_successMessage != null) ...[
            const SizedBox(height: 8),
            _buildStatusMessage(_successMessage!, isError: false),
          ],
        ],
      ),
    );
  }

  Widget _buildAppliedDiscount(AppliedDiscount appliedDiscount) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.green[200]!),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appliedDiscount.discount.code,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.green,
                  ),
                ),
                Text(
                  appliedDiscount.discount.description,
                  style: TextStyle(fontSize: 14, color: Colors.green[700]),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'You saved: ',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.green,
                      ),
                    ),
                    PriceDisplay(
                      appliedDiscount.discountAmount,
                      sourceCurrency: 'ETB',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _removeCoupon,
            icon: const Icon(Icons.close, color: Colors.green, size: 20),
            tooltip: 'Remove coupon',
          ),
        ],
      ),
    );
  }

  Widget _buildCouponInputForm() {
    return Row(
      children: [
        // Coupon code input
        Expanded(
          child: TextField(
            controller: _couponController,
            decoration: InputDecoration(
              hintText: 'Enter coupon code',
              hintStyle: TextStyle(color: Colors.grey[400]),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.black),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
            ),
            textCapitalization: TextCapitalization.characters,
            onSubmitted: (_) => _applyCoupon(),
          ),
        ),

        const SizedBox(width: 12),

        // Apply button
        SizedBox(
          height: 48,
          child: ElevatedButton(
            onPressed: _isValidating ? null : _applyCoupon,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppDesignSystem.primary,
              foregroundColor: Colors.black, // Dark text on gold
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20),
            ),
            child:
                _isValidating
                    ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                      ),
                    )
                    : const Text(
                      'Apply',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusMessage(String message, {required bool isError}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isError ? Colors.red[50] : Colors.green[50],
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isError ? Colors.red[200]! : Colors.green[200]!,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            size: 16,
            color: isError ? Colors.red : Colors.green,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 14,
                color: isError ? Colors.red[700] : Colors.green[700],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _applyCoupon() async {
    final couponCode = _couponController.text.trim();
    if (couponCode.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter a coupon code';
        _successMessage = null;
      });
      return;
    }

    setState(() {
      _isValidating = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final cartNotifier = ref.read(cartProviderNotifier.notifier);
      final result = await cartNotifier.applyDiscount(couponCode);

      if (result.isValid && result.discount != null) {
        setState(() {
          _successMessage =
              'Coupon "${result.discount!.code}" applied successfully! '
              'You saved ${result.discountAmount.toStringAsFixed(2)} Birr';
          _errorMessage = null;
        });
        _couponController.clear();
      } else {
        setState(() {
          _errorMessage = result.errorMessage ?? 'Invalid coupon code';
          _successMessage = null;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to apply coupon. Please try again.';
        _successMessage = null;
      });
    } finally {
      setState(() {
        _isValidating = false;
      });
    }
  }

  void _removeCoupon() {
    final cartNotifier = ref.read(cartProviderNotifier.notifier);
    cartNotifier.removeDiscount();

    setState(() {
      _errorMessage = null;
      _successMessage = null;
    });

    // Show snackbar
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Coupon removed'),
        duration: Duration(seconds: 2),
      ),
    );
  }
}
