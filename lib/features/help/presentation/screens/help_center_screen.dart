import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class HelpCenterScreen extends StatelessWidget {
  const HelpCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Help Center'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'HEY WE,\nHOW CAN WE HELP?',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: const [
                Icon(Icons.local_shipping, size: 24),
                SizedBox(width: 8),
                Text(
                  'Get help with a recent order',
                  style: TextStyle(fontSize: 16),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'SHORTCUTS',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: const [
                  _ShortcutCard(title: 'Track My Order'),
                  SizedBox(width: 16),
                  _ShortcutCard(title: 'Returns & Refunds'),
                  SizedBox(width: 16),
                  _ShortcutCard(title: 'Help with My Order'),
                  SizedBox(width: 16),
                  _ShortcutCard(title: 'Payments & General Questions'),
                  SizedBox(width: 16),
                  _ShortcutCard(title: 'Check Gift Card Balance'),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'FAQS',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _FAQItem(
              title: 'All FAQs', 
              articles: 20, 
              onTap: () => context.push('/faq'),
            ),
            const Divider(),
            const _FAQItem(title: 'Returns', articles: 5),
            const Divider(),
            const _FAQItem(title: 'Shipping', articles: 4),
            const Divider(),
            const _FAQItem(title: 'Orders', articles: 3),
            const Divider(),
            const _FAQItem(title: 'Payments', articles: 6),
            const SizedBox(height: 24),
            const Text(
              'SUPPORT',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.chat, color: Colors.blue),
              title: const Text('Live Chat Support'),
              subtitle: const Text('Chat with our support team'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () => context.push('/customer-support-chat'),
            ),
            const SizedBox(height: 24),
            const Text(
              'LEGAL',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.description, color: Colors.grey),
              title: const Text('Terms of Service'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () => context.push('/terms-of-service'),
            ),
            ListTile(
              leading: const Icon(Icons.privacy_tip, color: Colors.green),
              title: const Text('Privacy Policy'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () => context.push('/privacy-policy'),
            ),
            const SizedBox(height: 24),
            const Text(
              'ACCOUNT',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              title: const Text('I want to edit my info'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () => context.push('/my-info'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShortcutCard extends StatelessWidget {
  final String title;

  const _ShortcutCard({required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const Icon(
            Icons.arrow_forward,
            size: 16,
            color: Colors.black,
          ),
        ],
      ),
    );
  }
}

class _FAQItem extends StatelessWidget {
  final String title;
  final int articles;
  final VoidCallback? onTap;

  const _FAQItem({required this.title, required this.articles, this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(title),
      trailing: Text('$articles Articles'),
      onTap: onTap,
    );
  }
}
