import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/shared/widgets/login_promotional_sheet.dart';

class ProductChatScreen extends ConsumerStatefulWidget {
  final String productId;
  final String sellerId;
  final String productName;
  final String? sellerName;

  const ProductChatScreen({
    super.key,
    required this.productId,
    required this.sellerId,
    required this.productName,
    this.sellerName,
  });

  @override
  ConsumerState<ProductChatScreen> createState() => _ProductChatScreenState();
}

class _ProductChatScreenState extends ConsumerState<ProductChatScreen> {
  final _controller = TextEditingController();

  CollectionReference<Map<String, dynamic>> get _messages =>
      FirebaseFirestore.instance
          .collection('product_chats')
          .doc(widget.productId)
          .collection('messages');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final authState = ref.read(authServiceProvider);
    final user = authState.user;
    if (!authState.isAuthenticated || user == null) {
      LoginPromotionalSheet.show(context);
      return;
    }
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    await _messages.add({
      'text': text,
      'senderId': user.id,
      'senderName': user.displayName,
      'sellerId': widget.sellerId,
      'productId': widget.productId,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authServiceProvider);
    final title = widget.sellerName?.isNotEmpty == true
        ? 'Chat with ${widget.sellerName}'
        : 'Chat with seller';
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream:
                  _messages.orderBy('createdAt', descending: true).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Text(
                      'Start the conversation about ${widget.productName}',
                      style: AppDesignSystem.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  );
                }
                final userId = authState.user?.id;
                final messages = snapshot.data!.docs;
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final data = messages[index].data();
                    final isMe = data['senderId'] == userId;
                    return Align(
                      alignment:
                          isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color:
                              isMe
                                  ? AppDesignSystem.primary
                                  : AppDesignSystem.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          data['text']?.toString() ?? '',
                          style: AppDesignSystem.bodyMedium.copyWith(
                            color:
                                isMe
                                    ? AppDesignSystem.onPrimary
                                    : AppDesignSystem.onSurface,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: const InputDecoration(
                        hintText: 'Write a message...',
                      ),
                      enabled: authState.isAuthenticated,
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed:
                        authState.isAuthenticated ? _sendMessage : null,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
