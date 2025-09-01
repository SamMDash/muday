import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/orders/data/models/order_model.dart';
import 'package:zemen/features/orders/presentation/providers/order_provider.dart';
import 'package:zemen/shared/widgets/app_bar_widget.dart';

class OrderCancellationScreen extends ConsumerStatefulWidget {
  final OrderModel order;
  
  const OrderCancellationScreen({
    super.key,
    required this.order,
  });

  @override
  ConsumerState<OrderCancellationScreen> createState() => _OrderCancellationScreenState();
}

class _OrderCancellationScreenState extends ConsumerState<OrderCancellationScreen> {
  String? _selectedReason;
  final TextEditingController _customReasonController = TextEditingController();
  bool _isLoading = false;

  final List<String> _cancellationReasons = [
    'Changed my mind',
    'Found a better price elsewhere',
    'No longer needed',
    'Ordered by mistake',
    'Delivery taking too long',
    'Payment issues',
    'Other',
  ];

  @override
  void dispose() {
    _customReasonController.dispose();
    super.dispose();
  }

  Future<void> _cancelOrder() async {
    if (_selectedReason == null) {
      _showErrorSnackBar('Please select a reason for cancellation');
      return;
    }
    
    String reason = _selectedReason!;
    if (_selectedReason == 'Other') {
      if (_customReasonController.text.trim().isEmpty) {
        _showErrorSnackBar('Please specify your reason');
        return;
      }
      reason = _customReasonController.text.trim();
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final success = await ref.read(orderProvider.notifier).cancelOrder(widget.order.id, reason);
      
      if (success && mounted) {
        _showSuccessDialog();
      }
    } catch (e) {
      if (mounted) {
        _showErrorSnackBar('Failed to cancel order: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        icon: const Icon(
          Icons.check_circle,
          color: Colors.green,
          size: 48,
        ),
        title: const Text('Order Cancelled'),
        content: Text(
          'Your order #${widget.order.shortId} has been cancelled successfully. '
          'Any payment will be refunded within 3-5 business days.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(); // Close dialog
              Navigator.of(context).pop(); // Go back to previous screen
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        title: 'Cancel Order #${widget.order.shortId}',
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildCancellationForm(),
      bottomNavigationBar: _buildBottomActions(),
    );
  }

  Widget _buildCancellationForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Order summary
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Order Summary',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                Text('Order ID: #${widget.order.shortId}'),
                Text('Order Date: ${widget.order.formattedDate}'),
                Text('Total: ${widget.order.formattedTotal}'),
                Text('Status: ${widget.order.statusText}'),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Cancellation reason section
          const Text(
            'Why are you cancelling this order?',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          
          // Reason options
          ..._cancellationReasons.map(
            (reason) => RadioListTile<String>(
              title: Text(reason),
              value: reason,
              groupValue: _selectedReason,
              onChanged: (value) {
                setState(() {
                  _selectedReason = value;
                });
              },
            ),
          ),
          
          // Custom reason input
          if (_selectedReason == 'Other') ...[
            const SizedBox(height: 16),
            TextField(
              controller: _customReasonController,
              decoration: const InputDecoration(
                labelText: 'Please specify your reason',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
          
          const SizedBox(height: 24),
          
          // Important notes
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.orange[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.orange[200]!),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Important Notes:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  '• Once cancelled, this order cannot be restored\n'
                  '• Refunds will be processed within 3-5 business days\n'
                  '• You will receive an email confirmation',
                  style: TextStyle(fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActions() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
              child: const Text('Keep Order'),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ElevatedButton(
              onPressed: _isLoading ? null : _cancelOrder,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text('Cancel Order'),
            ),
          ),
        ],
      ),
    );
  }
}