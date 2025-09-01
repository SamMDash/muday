import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class CustomerSupportChatScreen extends StatefulWidget {
  const CustomerSupportChatScreen({super.key});

  @override
  State<CustomerSupportChatScreen> createState() => _CustomerSupportChatScreenState();
}

class _CustomerSupportChatScreenState extends State<CustomerSupportChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final List<ChatMessage> _messages = [
    ChatMessage(
      message: "Hello! Welcome to Zemen Customer Support. How can I help you today?",
      isFromSupport: true,
      timestamp: DateTime.now().subtract(const Duration(seconds: 30)),
    ),
  ];

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    if (_messageController.text.trim().isEmpty) return;

    final message = ChatMessage(
      message: _messageController.text.trim(),
      isFromSupport: false,
      timestamp: DateTime.now(),
    );

    setState(() {
      _messages.add(message);
    });

    _messageController.clear();

    // Simulate support response
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        _simulateSupportResponse(message.message);
      }
    });
  }

  void _simulateSupportResponse(String userMessage) {
    String response;
    final lowerMessage = userMessage.toLowerCase();

    if (lowerMessage.contains('order') || lowerMessage.contains('track')) {
      response = "I'd be happy to help you with your order! Could you please provide your order number? You can find it in your email confirmation or in the app under 'Order History'.";
    } else if (lowerMessage.contains('return') || lowerMessage.contains('refund')) {
      response = "Our return policy allows returns within 30 days of purchase. Would you like me to help you start a return or do you have questions about our return policy?";
    } else if (lowerMessage.contains('shipping') || lowerMessage.contains('delivery')) {
      response = "We offer standard shipping (3-5 business days) and express shipping (1-2 business days). Free shipping is available for orders over \$50. What specific shipping question can I help with?";
    } else if (lowerMessage.contains('payment') || lowerMessage.contains('charge')) {
      response = "I can help with payment-related questions. Are you having trouble with a payment, or do you need information about our accepted payment methods?";
    } else if (lowerMessage.contains('account') || lowerMessage.contains('login')) {
      response = "I can assist with account-related issues. Are you having trouble logging in, or do you need help updating your account information?";
    } else if (lowerMessage.contains('discount') || lowerMessage.contains('coupon') || lowerMessage.contains('promo')) {
      response = "I can help with discount codes and promotions! Are you looking for current offers or having trouble applying a discount code?";
    } else {
      response = "Thank you for your message. I'll connect you with a specialist who can better assist you. In the meantime, you might find our FAQ section helpful, or you can email us at support@zemen.com.";
    }

    final supportMessage = ChatMessage(
      message: response,
      isFromSupport: true,
      timestamp: DateTime.now(),
    );

    if (mounted) {
      setState(() {
        _messages.add(supportMessage);
      });
    }
  }

  Future<void> _contactEmail() async {
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: 'support@zemen.com',
      query: 'subject=Customer Support Request',
    );
    
    if (await canLaunchUrl(emailUri)) {
      await launchUrl(emailUri);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open email client')),
        );
      }
    }
  }

  Future<void> _contactPhone() async {
    final Uri phoneUri = Uri(
      scheme: 'tel',
      path: '+1-800-ZEMEN-HELP',
    );
    
    if (await canLaunchUrl(phoneUri)) {
      await launchUrl(phoneUri);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open phone app')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer Support'),
        backgroundColor: Colors.white,
        elevation: 1,
        foregroundColor: Colors.black,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'email':
                  _contactEmail();
                  break;
                case 'phone':
                  _contactPhone();
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'email',
                child: Row(
                  children: [
                    Icon(Icons.email, color: Colors.black54),
                    SizedBox(width: 8),
                    Text('Email Support'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'phone',
                child: Row(
                  children: [
                    Icon(Icons.phone, color: Colors.black54),
                    SizedBox(width: 8),
                    Text('Call Support'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Chat messages
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                return _buildMessageBubble(message);
              },
            ),
          ),
          
          // Quick actions
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              border: Border(
                top: BorderSide(color: Colors.grey[200]!),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Quick Actions',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    _buildQuickActionChip('Track my order', Icons.local_shipping),
                    _buildQuickActionChip('Return/Refund', Icons.keyboard_return),
                    _buildQuickActionChip('Payment issue', Icons.payment),
                    _buildQuickActionChip('Account help', Icons.person),
                  ],
                ),
              ],
            ),
          ),
          
          // Message input
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(color: Colors.grey[300]!),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: 'Type your message...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(color: Theme.of(context).primaryColor),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    maxLines: null,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: Theme.of(context).primaryColor,
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white, size: 20),
                    onPressed: _sendMessage,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: message.isFromSupport 
            ? MainAxisAlignment.start 
            : MainAxisAlignment.end,
        children: [
          if (message.isFromSupport) ...[
            CircleAvatar(
              radius: 16,
              backgroundColor: Theme.of(context).primaryColor,
              child: const Icon(Icons.support_agent, size: 18, color: Colors.white),
            ),
            const SizedBox(width: 8),
          ],
          
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: message.isFromSupport 
                    ? Colors.grey[200] 
                    : Theme.of(context).primaryColor,
                borderRadius: BorderRadius.circular(18).copyWith(
                  bottomLeft: message.isFromSupport 
                      ? const Radius.circular(4) 
                      : const Radius.circular(18),
                  bottomRight: message.isFromSupport 
                      ? const Radius.circular(18) 
                      : const Radius.circular(4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message.message,
                    style: TextStyle(
                      color: message.isFromSupport ? Colors.black87 : Colors.white,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatTime(message.timestamp),
                    style: TextStyle(
                      color: message.isFromSupport ? Colors.grey[600] : Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          if (!message.isFromSupport) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 16,
              backgroundColor: Colors.grey[400],
              child: const Icon(Icons.person, size: 18, color: Colors.white),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildQuickActionChip(String label, IconData icon) {
    return ActionChip(
      avatar: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      onPressed: () {
        _messageController.text = 'I need help with: $label';
        _sendMessage();
      },
      backgroundColor: Colors.white,
      side: BorderSide(color: Colors.grey[300]!),
    );
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    
    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${dateTime.day}/${dateTime.month}';
    }
  }
}

class ChatMessage {
  final String message;
  final bool isFromSupport;
  final DateTime timestamp;

  ChatMessage({
    required this.message,
    required this.isFromSupport,
    required this.timestamp,
  });
}