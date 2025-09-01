import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy Policy'),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () {
              Clipboard.setData(const ClipboardData(
                text: 'Check out Zemen\'s Privacy Policy: https://zemen.com/privacy'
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
              'Privacy Policy',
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
              'Introduction',
              'At Zemen, we take your privacy seriously. This Privacy Policy explains how we collect, use, disclose, and safeguard your information when you use our mobile application and website.',
            ),
            
            _buildSection(
              'Information We Collect',
              'We may collect several types of information from and about users of our Service:\n\n• Personal Information: Name, email address, phone number, shipping address, billing address\n• Payment Information: Credit card details, billing information (processed securely by our payment partners)\n• Account Information: Username, password, preferences, order history\n• Device Information: IP address, browser type, device identifiers, operating system\n• Usage Data: How you interact with our Service, pages visited, time spent, features used',
            ),
            
            _buildSection(
              'How We Use Your Information',
              'We use the information we collect to:\n\n• Provide, operate, and maintain our Service\n• Process transactions and send related information\n• Send you technical notices, updates, security alerts, and support messages\n• Respond to your comments, questions, and provide customer service\n• Monitor and analyze usage and trends to improve your experience\n• Personalize and improve our Service\n• Send you marketing communications (with your consent)\n• Detect, investigate, and prevent fraudulent transactions',
            ),
            
            _buildSection(
              'How We Share Your Information',
              'We may share your information in the following situations:\n\n• Service Providers: With third-party vendors who perform services on our behalf\n• Payment Processors: To process payments (they have their own privacy policies)\n• Legal Requirements: When required by law or to protect our rights\n• Business Transfers: In connection with any merger, sale, or acquisition\n• With Your Consent: When you have given us explicit permission to share specific information',
            ),
            
            _buildSection(
              'Data Security',
              'We implement appropriate security measures to protect your personal information. However, no method of transmission over the Internet or electronic storage is 100% secure. While we strive to protect your information, we cannot guarantee absolute security.',
            ),
            
            _buildSection(
              'Your Privacy Rights',
              'Depending on your location, you may have the following rights regarding your personal information:\n\n• Access: Request access to your personal information\n• Correction: Request correction of inaccurate information\n• Deletion: Request deletion of your personal information\n• Portability: Request a copy of your data in a machine-readable format\n• Opt-out: Opt out of marketing communications\n• Restriction: Request restriction of processing in certain circumstances',
            ),
            
            _buildSection(
              'Cookies and Tracking Technologies',
              'We use cookies and similar tracking technologies to track activity on our Service. You can instruct your browser to refuse all cookies or to indicate when a cookie is being sent. However, if you do not accept cookies, you may not be able to use some portions of our Service.',
            ),
            
            _buildSection(
              'Third-Party Links',
              'Our Service may contain links to third-party websites. We are not responsible for the privacy practices or content of these third parties. We encourage you to review the privacy policies of any third-party sites you visit.',
            ),
            
            _buildSection(
              'Children\'s Privacy',
              'Our Service is not intended for children under 13 years of age. We do not knowingly collect personal information from children under 13. If we become aware that we have collected personal information from a child under 13, we will take steps to delete such information.',
            ),
            
            _buildSection(
              'International Data Transfers',
              'Your information may be transferred to and processed in countries other than your own. We will take appropriate measures to ensure that your personal information receives an adequate level of protection.',
            ),
            
            _buildSection(
              'Data Retention',
              'We will retain your personal information only for as long as is necessary for the purposes set out in this Privacy Policy or as required by law. We will retain and use your information to comply with legal obligations, resolve disputes, and enforce our agreements.',
            ),
            
            _buildSection(
              'Updates to This Policy',
              'We may update our Privacy Policy from time to time. We will notify you of any changes by posting the new Privacy Policy on this page and updating the "Last updated" date. We recommend reviewing this Privacy Policy periodically.',
            ),
            
            _buildSection(
              'Contact Us',
              'If you have questions or concerns about this Privacy Policy, please contact us at:\n\nEmail: privacy@zemen.com\nPhone: 1-800-ZEMEN-HELP\nMail: Zemen Privacy Officer\n123 Commerce Street\nE-commerce City, EC 12345',
            ),
            
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green[200]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.security, color: Colors.green[700]),
                      const SizedBox(width: 8),
                      Text(
                        'Your Privacy Matters',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.green[700],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'We are committed to protecting your privacy and being transparent about how we use your data. If you have any questions, please don\'t hesitate to contact us.',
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