import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/orders/data/models/order_model.dart';
import 'package:zemen/features/orders/presentation/providers/order_provider.dart';
import 'package:zemen/shared/widgets/app_bar_widget.dart';

class OrderReturnScreen extends ConsumerStatefulWidget {
  final OrderModel order;
  
  const OrderReturnScreen({
    super.key,
    required this.order,
  });

  @override
  ConsumerState<OrderReturnScreen> createState() => _OrderReturnScreenState();
}

class _OrderReturnScreenState extends ConsumerState<OrderReturnScreen> {
  String? _selectedReason;
  final TextEditingController _customReasonController = TextEditingController();
  final TextEditingController _conditionController = TextEditingController();
  bool _isLoading = false;

  final List<String> _returnReasons = [
    'Product damaged/defective',
    'Product not as described',
    'Wrong item received',
    'Size/fit issues',
    'Quality not as expected',
    'Changed my mind',
    'Better price elsewhere',
    'Other',
  ];

  @override
  void dispose() {
    _customReasonController.dispose();
    _conditionController.dispose();
    super.dispose();
  }

  Future<void> _requestReturn() async {
    if (_selectedReason == null) {
      _showErrorSnackBar('Please select a reason for return');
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
      final success = await ref.read(orderProvider.notifier).requestReturn(widget.order.id, reason);
      
      if (success && mounted) {
        _showSuccessDialog();
      }
    } catch (e) {
      if (mounted) {
        _showErrorSnackBar('Failed to request return: ${e.toString()}');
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
        title: const Text('Return Request Submitted'),
        content: Text(
          'Your return request for order #${widget.order.shortId} has been submitted successfully. '
          'We will review your request and contact you within 24-48 hours with further instructions.',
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
        title: 'Return Order #${widget.order.shortId}',
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildReturnForm(),
      bottomNavigationBar: _buildBottomActions(),
    );
  }

  Widget _buildReturnForm() {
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
                if (widget.order.deliveredAt != null)
                  Text('Delivered: ${widget.order.deliveredAt!.toLocal().toString().split(' ')[0]}'),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Return eligibility info
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.green[200]!),
            ),
            child: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'This order is eligible for return within 30 days of delivery.',
                    style: TextStyle(color: Colors.green),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Return reason section
          const Text(
            'Why are you returning this order?',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          
          // Reason options
          ..._returnReasons.map(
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
          
          // Product condition section
          const Text(
            'Product Condition',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _conditionController,
            decoration: const InputDecoration(
              labelText: 'Describe the current condition of the product (optional)',
              hintText: 'e.g., unopened, used once, has defects, etc.',
              border: OutlineInputBorder(),
            ),
            maxLines: 3,
          ),
          
          const SizedBox(height: 24),
          
          // Return process info
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.blue[200]!),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Return Process:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  '1. Submit return request\n'
                  '2. We review and approve (24-48 hours)\n'
                  '3. We send return shipping label\n'
                  '4. Ship product back to us\n'
                  '5. Refund processed after inspection (3-5 days)',
                  style: TextStyle(fontSize: 14),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 16),
          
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
                  '• Product must be in original condition\n'
                  '• Include all original packaging and accessories\n'
                  '• Return shipping is free for defective items\n'
                  '• Processing may take 7-14 business days',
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
              child: const Text('Cancel'),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ElevatedButton(
              onPressed: _isLoading ? null : _requestReturn,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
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
                  : const Text('Submit Return'),
            ),
          ),
        ],
      ),
    );
  }
}