import 'package:flutter/material.dart';

class PaymentScreen extends StatelessWidget {
  final double amount;

  const PaymentScreen({Key? key, required this.amount}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Payment')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Total Amount: \\$${amount.toStringAsFixed(2)}',
              style: TextStyle(fontSize: 18, color: Theme.of(context).textTheme.bodyLarge?.color),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                // Simulate payment processing
                Future.delayed(Duration(seconds: 2), () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Payment Successful!')),
                  );
                  Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
                });
              },
              child: Text('Confirm Payment'),
            ),
          ],
        ),
      ),
    );
  }
}