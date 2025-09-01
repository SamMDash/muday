import 'package:flutter/material.dart';

class FAQScreen extends StatefulWidget {
  const FAQScreen({super.key});

  @override
  State<FAQScreen> createState() => _FAQScreenState();
}

class _FAQScreenState extends State<FAQScreen> {
  final List<FAQItem> _faqItems = [
    // Shipping FAQs
    FAQItem(
      category: 'Shipping',
      question: 'How long does shipping take?',
      answer: 'Standard shipping takes 3-5 business days. Express shipping takes 1-2 business days. Free shipping is available for orders over \$50.',
    ),
    FAQItem(
      category: 'Shipping',
      question: 'Do you ship internationally?',
      answer: 'Yes, we ship to over 50 countries worldwide. International shipping rates and delivery times vary by destination.',
    ),
    FAQItem(
      category: 'Shipping',
      question: 'Can I track my order?',
      answer: 'Yes! Once your order ships, you\'ll receive a tracking number via email. You can also track your order in the app under "Order History".',
    ),
    FAQItem(
      category: 'Shipping',
      question: 'What if my package is lost or damaged?',
      answer: 'If your package is lost or arrives damaged, please contact our customer support within 7 days. We\'ll replace your order or provide a full refund.',
    ),

    // Returns FAQs
    FAQItem(
      category: 'Returns',
      question: 'What is your return policy?',
      answer: 'We offer a 30-day return policy for unused items in original condition. Returns are free for defective items.',
    ),
    FAQItem(
      category: 'Returns',
      question: 'How do I return an item?',
      answer: 'Go to Order History > Select your order > Click "Return Item". Follow the instructions to print a return label.',
    ),
    FAQItem(
      category: 'Returns',
      question: 'When will I receive my refund?',
      answer: 'Refunds are processed within 3-5 business days after we receive your returned item. It may take additional time to appear in your account.',
    ),
    FAQItem(
      category: 'Returns',
      question: 'Can I exchange an item?',
      answer: 'Currently, we don\'t offer direct exchanges. Please return the item and place a new order for the desired product.',
    ),
    FAQItem(
      category: 'Returns',
      question: 'What items cannot be returned?',
      answer: 'Personalized items, intimate apparel, and items marked as final sale cannot be returned for hygiene and safety reasons.',
    ),

    // Orders FAQs
    FAQItem(
      category: 'Orders',
      question: 'Can I modify or cancel my order?',
      answer: 'You can modify or cancel your order within 1 hour of placing it. After that, the order is processed and cannot be changed.',
    ),
    FAQItem(
      category: 'Orders',
      question: 'Why was my order cancelled?',
      answer: 'Orders may be cancelled due to payment issues, inventory shortages, or shipping restrictions. You\'ll receive an email explanation.',
    ),
    FAQItem(
      category: 'Orders',
      question: 'How do I use a discount code?',
      answer: 'Enter your discount code at checkout in the "Discount Code" field. The discount will be applied to your order total.',
    ),

    // Payments FAQs
    FAQItem(
      category: 'Payments',
      question: 'What payment methods do you accept?',
      answer: 'We accept all major credit cards (Visa, MasterCard, American Express), PayPal, Apple Pay, and Google Pay.',
    ),
    FAQItem(
      category: 'Payments',
      question: 'Is my payment information secure?',
      answer: 'Yes, we use industry-standard encryption and work with secure payment processors. We never store your complete payment information.',
    ),
    FAQItem(
      category: 'Payments',
      question: 'Why was my payment declined?',
      answer: 'Payments can be declined for various reasons: insufficient funds, expired card, incorrect billing information, or bank security measures.',
    ),
    FAQItem(
      category: 'Payments',
      question: 'Can I pay with multiple payment methods?',
      answer: 'Currently, you can only use one payment method per order. You can use gift cards in combination with other payment methods.',
    ),
    FAQItem(
      category: 'Payments',
      question: 'Do you offer payment plans?',
      answer: 'We\'re working on offering payment plans. Currently, we accept full payment only at checkout.',
    ),
    FAQItem(
      category: 'Payments',
      question: 'How do gift cards work?',
      answer: 'Gift cards can be purchased and used for any products. Enter the gift card code at checkout to apply the balance to your order.',
    ),

    // Account FAQs
    FAQItem(
      category: 'Account',
      question: 'How do I create an account?',
      answer: 'You can create an account by clicking "Sign Up" and filling in your details, or by signing in with Google.',
    ),
    FAQItem(
      category: 'Account',
      question: 'I forgot my password. What do I do?',
      answer: 'Click "Forgot Password" on the login screen, enter your email, and we\'ll send you a password reset link.',
    ),
    FAQItem(
      category: 'Account',
      question: 'How do I update my account information?',
      answer: 'Go to Profile > My Info to update your personal information, addresses, and account settings.',
    ),
    FAQItem(
      category: 'Account',
      question: 'Can I delete my account?',
      answer: 'Yes, you can delete your account by going to Settings > Account > Delete Account. This action cannot be undone.',
    ),
  ];

  String _selectedCategory = 'All';
  final List<String> _categories = ['All', 'Shipping', 'Returns', 'Orders', 'Payments', 'Account'];

  List<FAQItem> get _filteredFAQs {
    if (_selectedCategory == 'All') {
      return _faqItems;
    }
    return _faqItems.where((faq) => faq.category == _selectedCategory).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Frequently Asked Questions'),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: Column(
        children: [
          // Category filter
          Container(
            height: 50,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final category = _categories[index];
                final isSelected = category == _selectedCategory;
                
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(category),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedCategory = category;
                      });
                    },
                    backgroundColor: Colors.grey[200],
                    selectedColor: Theme.of(context).primaryColor,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : Colors.black87,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                );
              },
            ),
          ),
          
          // FAQ List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _filteredFAQs.length,
              itemBuilder: (context, index) {
                final faq = _filteredFAQs[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ExpansionTile(
                    title: Text(
                      faq.question,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        faq.category,
                        style: TextStyle(
                          color: Theme.of(context).primaryColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Text(
                          faq.answer,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class FAQItem {
  final String category;
  final String question;
  final String answer;

  FAQItem({
    required this.category,
    required this.question,
    required this.answer,
  });
}