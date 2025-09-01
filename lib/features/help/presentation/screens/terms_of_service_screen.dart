import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class TermsOfServiceScreen extends StatelessWidget {
  const TermsOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Terms of Service'),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () {
              Clipboard.setData(const ClipboardData(
                text: 'Check out Zemen\'s Terms of Service: https://zemen.com/terms'
              ));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Link copied to clipboard')),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Terms of Service',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Last updated: ${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-01',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 24),
            
            _buildSection(
              'Agreement to Terms',
              'By accessing and using the Zemen mobile application and website ("Service"), you accept and agree to be bound by the terms and provision of this agreement.',
            ),
            
            _buildSection(
              'Use License',
              'Permission is granted to temporarily download one copy of Zemen for personal, non-commercial transitory viewing only. This is the grant of a license, not a transfer of title, and under this license you may not:\n\n• modify or copy the materials;\n• use the materials for any commercial purpose or for any public display;\n• attempt to reverse engineer any software contained in Zemen;\n• remove any copyright or other proprietary notations from the materials.',
            ),
            
            _buildSection(
              'Account Terms',
              'When you create an account with us, you must provide information that is accurate, complete, and current at all times. You are responsible for safeguarding the password and for keeping your account information up to date.',
            ),
            
            _buildSection(
              'Products and Services',
              'All products are subject to availability. We reserve the right to discontinue any product at any time. Prices for our products are subject to change without notice.\n\nWe reserve the right to refuse service to anyone for any reason at any time.',
            ),
            
            _buildSection(
              'Payment Terms',
              'Payment is due at the time of purchase. We accept various forms of payment as displayed during checkout. All transactions are processed securely through our payment partners.\n\nPrices are listed in USD and are subject to applicable taxes.',
            ),
            
            _buildSection(
              'Shipping and Delivery',
              'We offer various shipping options with different delivery times. Delivery times are estimates and not guaranteed. Risk of loss and title for items pass to you upon delivery to the carrier.',
            ),
            
            _buildSection(
              'Returns and Refunds',
              'You may return most items within 30 days of delivery for a full refund. Items must be in original condition with all tags attached. Some items may not be eligible for return due to hygiene or safety reasons.',
            ),
            
            _buildSection(
              'User Content',
              'You retain ownership of any content you submit to our Service. However, by submitting content, you grant us a worldwide, royalty-free license to use, display, and distribute such content in connection with our Service.',
            ),
            
            _buildSection(
              'Prohibited Uses',
              'You may not use our Service:\n\n• for any unlawful purpose or to solicit others to perform unlawful acts;\n• to violate any international, federal, provincial, or state regulations, rules, laws, or local ordinances;\n• to infringe upon or violate our intellectual property rights or the intellectual property rights of others;\n• to harass, abuse, insult, harm, defame, slander, disparage, intimidate, or discriminate;\n• to submit false or misleading information.',
            ),
            
            _buildSection(
              'Limitation of Liability',
              'In no case shall Zemen, our directors, officers, employees, affiliates, agents, contractors, interns, suppliers, service providers or licensors be liable for any injury, loss, claim, or any direct, indirect, incidental, punitive, special, or consequential damages of any kind.',
            ),
            
            _buildSection(
              'Privacy Policy',
              'Your privacy is important to us. Please review our Privacy Policy, which also governs your use of the Service, to understand our practices.',
            ),
            
            _buildSection(
              'Changes to Terms',
              'We reserve the right, at our sole discretion, to modify or replace these Terms at any time. If a revision is material, we will try to provide at least 30 days notice prior to any new terms taking effect.',
            ),
            
            _buildSection(
              'Contact Information',
              'Questions about the Terms of Service should be sent to us at:\n\nEmail: legal@zemen.com\nPhone: 1-800-ZEMEN-HELP\nMail: Zemen Legal Department\n123 Commerce Street\nE-commerce City, EC 12345',
            ),
            
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue[200]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue[700]),
                      const SizedBox(width: 8),
                      Text(
                        'Need Help?',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.blue[700],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'If you have questions about these terms, please contact our customer support team. We\'re here to help!',
                    style: TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: const TextStyle(
              fontSize: 14,
              height: 1.6,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}