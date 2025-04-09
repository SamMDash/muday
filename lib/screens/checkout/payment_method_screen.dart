import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/providers/checkout_provider.dart';
import 'package:zemen/screens/checkout/order_review_screen.dart';
import 'package:zemen/widgets/app_bar_widget.dart';

class PaymentMethodScreen extends ConsumerStatefulWidget {
  static const routeName = '/payment-method';

  const PaymentMethodScreen({super.key});

  @override
  ConsumerState<PaymentMethodScreen> createState() => _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends ConsumerState<PaymentMethodScreen> {
  String? _selectedMethod;
  final List<Map<String, dynamic>> _paymentMethods = [
    {
      'id': 'card',
      'name': 'Credit/Debit Card',
      'icon': Icons.credit_card,
      'description': 'Pay using your credit or debit card'
    },
    {
      'id': 'paypal',
      'name': 'PayPal',
      'icon': Icons.paypal,
      'description': 'Pay using your PayPal account'
    },
    {
      'id': 'apple_pay',
      'name': 'Apple Pay',
      'icon': Icons.apple,
      'description': 'Pay using Apple Pay'
    },
    {
      'id': 'google_pay',
      'name': 'Google Pay',
      'icon': Icons.g_mobiledata,
      'description': 'Pay using Google Pay'
    },
    {
      'id': 'cash',
      'name': 'Cash on Delivery',
      'icon': Icons.money,
      'description': 'Pay when you receive your order'
    },
  ];

  @override
  void initState() {
    super.initState();
    // Pre-select payment method if exists
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final checkoutState = ref.read(checkoutProviderNotifier);
      _selectedMethod = checkoutState.paymentMethod;
    });
  }

  void _continueToReview() {
    if (_selectedMethod != null) {
      // Save payment method to provider
      ref.read(checkoutProviderNotifier.notifier)
          .savePaymentMethod(_selectedMethod!);
      
      // Navigate to order review screen
      Navigator.of(context).pushNamed(OrderReviewScreen.routeName);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(title: 'Payment Method'),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _paymentMethods.length,
              itemBuilder: (context, index) {
                final method = _paymentMethods[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 2,
                  child: RadioListTile<String>(
                    value: method['id'],
                    groupValue: _selectedMethod,
                    title: Row(
                      children: [
                        Icon(method['icon'] as IconData, size: 24),
                        const SizedBox(width: 12),
                        Text(
                          method['name'],
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(method['description']),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _selectedMethod = value;
                      });
                    },
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    isThreeLine: false,
                    activeColor: Theme.of(context).primaryColor,
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withValues(alpha: 0.3),
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _selectedMethod == null ? null : _continueToReview,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  disabledBackgroundColor: Colors.grey,
                ),
                child: const Text(
                  'Continue to Review',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}