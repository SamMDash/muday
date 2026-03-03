import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/chat/data/models/chat_message.dart';
import 'package:zemen/features/chat/services/chat_service.dart';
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
  Timer? _pollTimer;
  List<ChatMessage> _messages = const [];
  bool _isLoading = true;
  bool _isSending = false;
  String? _error;

  ChatService get _chatService => ref.read(chatServiceProvider);

  @override
  void initState() {
    super.initState();
    _loadMessages(initial: true);
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      _loadMessages();
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadMessages({bool initial = false}) async {
    if (widget.sellerId.trim().isEmpty) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = 'Seller info is missing for this product';
        });
      }
      return;
    }

    try {
      final messages = await _chatService.getMessages(
        productId: widget.productId,
        sellerId: widget.sellerId,
      );

      if (!mounted) return;
      setState(() {
        _messages = messages;
        _isLoading = false;
        _error = null;
      });

      if (messages.isNotEmpty) {
        await _chatService.markMessagesRead(
          productId: widget.productId,
          sellerId: widget.sellerId,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        if (initial || _messages.isEmpty) {
          _error = 'Failed to load chat messages';
        }
      });
    }
  }

  Future<void> _sendMessage() async {
    final authState = ref.read(authServiceProvider);
    final user = authState.user;
    if (user == null) {
      LoginPromotionalSheet.show(context);
      return;
    }
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    if (_isSending) return;

    setState(() {
      _isSending = true;
    });

    _controller.clear();

    try {
      final sent = await _chatService.sendMessage(
        productId: widget.productId,
        sellerId: widget.sellerId,
        text: text,
      );
      if (!mounted) return;
      setState(() {
        _messages = [sent, ..._messages];
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to send message')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authServiceProvider);
    final title = widget.sellerName?.isNotEmpty == true
        ? 'Chat with ${widget.sellerName}'
        : 'Chat with seller';
    final currentUserId = authState.user?.id;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Column(
        children: [
          Expanded(
            child:
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(
                      child: Text(
                        _error!,
                        style: AppDesignSystem.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                    )
                    : _messages.isEmpty
                    ? Center(
                      child: Text(
                        'Start the conversation about ${widget.productName}',
                        style: AppDesignSystem.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                    )
                    : ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.all(16),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final message = _messages[index];
                        final isMe = message.senderId == currentUserId;
                        return Align(
                          alignment:
                              isMe
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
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
                              message.text,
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
                      enabled: authState.user != null && !_isSending,
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: authState.user != null && !_isSending
                        ? _sendMessage
                        : null,
                    icon: _isSending
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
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
