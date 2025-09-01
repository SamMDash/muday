import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/checkout/presentation/providers/checkout_provider.dart';
import 'package:zemen/features/checkout/services/shipping_service.dart';
import 'package:zemen/shared/widgets/app_bar_widget.dart';

class ShippingOptionsScreen extends ConsumerStatefulWidget {
  static const routeName = '/shipping-options';
  
  const ShippingOptionsScreen({super.key});

  @override
  ConsumerState<ShippingOptionsScreen> createState() => _ShippingOptionsScreenState();
}

class _ShippingOptionsScreenState extends ConsumerState<ShippingOptionsScreen> {
  @override
  Widget build(BuildContext context) {
    final checkoutState = ref.watch(checkoutProviderNotifier);
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBarWidget(
        title: 'Shipping Options',
        showBackButton: true,
      ),
      body: Column(
        children: [
          // Shipping address summary
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withValues(alpha: 0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.location_on_outlined, 
                         color: theme.primaryColor, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Shipping Address',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[800],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (checkoutState.shippingAddress != null) ...[
                  Text(
                    _formatAddress(checkoutState.shippingAddress!),
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                      height: 1.4,
                    ),
                  ),
                ] else ...[
                  Text(
                    'No shipping address set',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.red[600],
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Shipping options list
          Expanded(
            child: checkoutState.availableShippingOptions.isEmpty
                ? _buildEmptyState()
                : _buildShippingOptionsList(checkoutState),
          ),

          // Continue button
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
                onPressed: checkoutState.selectedShippingOption != null
                    ? _continueToPayment
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.primaryColor,
                  disabledBackgroundColor: Colors.grey[300],
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                child: Text(
                  'Continue to Payment',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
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

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.local_shipping_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No shipping options available',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Please check your shipping address',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShippingOptionsList(CheckoutState checkoutState) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: checkoutState.availableShippingOptions.length,
      itemBuilder: (context, index) {
        final option = checkoutState.availableShippingOptions[index];
        final isSelected = checkoutState.selectedShippingOption == option;
        
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          child: _buildShippingOptionCard(option, isSelected),
        );
      },
    );
  }

  Widget _buildShippingOptionCard(ShippingOption option, bool isSelected) {
    final theme = Theme.of(context);
    
    return InkWell(
      onTap: () => _selectShippingOption(option),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? theme.primaryColor : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Radio button
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? theme.primaryColor : Colors.grey[400]!,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: theme.primaryColor,
                        ),
                      ),
                    )
                  : null,
            ),
            
            const SizedBox(width: 16),
            
            // Shipping method icon
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _getMethodColor(option.method).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                _getMethodIcon(option.method),
                color: _getMethodColor(option.method),
                size: 20,
              ),
            ),
            
            const SizedBox(width: 16),
            
            // Shipping details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        option.description,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (option.isRecommended) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6, 
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green[100],
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'RECOMMENDED',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Colors.green[700],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    option.deliveryTime,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                  if (option.additionalInfo != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      option.additionalInfo!,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.blue[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            
            // Price
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  option.formattedCost,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: option.isFree ? Colors.green[600] : Colors.grey[800],
                  ),
                ),
                if (option.isFree && option.method != ShippingMethod.pickup) ...[
                  Text(
                    'SAVED',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Colors.green[600],
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData _getMethodIcon(ShippingMethod method) {
    switch (method) {
      case ShippingMethod.standard:
        return Icons.local_shipping_outlined;
      case ShippingMethod.expedited:
        return Icons.rocket_launch_outlined;
      case ShippingMethod.twoDay:
        return Icons.flash_on_outlined;
      case ShippingMethod.overnight:
        return Icons.flight_takeoff_outlined;
      case ShippingMethod.pickup:
        return Icons.store_outlined;
    }
  }

  Color _getMethodColor(ShippingMethod method) {
    switch (method) {
      case ShippingMethod.standard:
        return Colors.blue;
      case ShippingMethod.expedited:
        return Colors.orange;
      case ShippingMethod.twoDay:
        return Colors.purple;
      case ShippingMethod.overnight:
        return Colors.red;
      case ShippingMethod.pickup:
        return Colors.green;
    }
  }

  void _selectShippingOption(ShippingOption option) {
    ref.read(checkoutProviderNotifier.notifier).selectShippingOption(option);
  }

  void _continueToPayment() {
    Navigator.of(context).pushNamed('/payment-method');
  }

  String _formatAddress(Map<String, dynamic> address) {
    final parts = <String>[];
    
    if (address['address'] != null) parts.add(address['address']);
    if (address['city'] != null) parts.add(address['city']);
    if (address['state'] != null && address['postalCode'] != null) {
      parts.add('${address['state']} ${address['postalCode']}');
    } else {
      if (address['state'] != null) parts.add(address['state']);
      if (address['postalCode'] != null) parts.add(address['postalCode']);
    }
    if (address['country'] != null) parts.add(address['country']);
    
    return parts.join('\n');
  }
}