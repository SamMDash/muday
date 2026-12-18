import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/moderation/services/moderation_service.dart';

/// Shows a dialog allowing users to block an abusive user or seller.
/// Complies with Apple App Store Guideline 1.2 and Google Play UGC policies.
Future<bool?> showBlockUserDialog(
  BuildContext context, {
  required String userId,
  String? userName,
}) {
  return showDialog<bool>(
    context: context,
    builder: (context) => BlockUserDialog(
      userId: userId,
      userName: userName,
    ),
  );
}

class BlockUserDialog extends ConsumerStatefulWidget {
  final String userId;
  final String? userName;

  const BlockUserDialog({
    super.key,
    required this.userId,
    this.userName,
  });

  @override
  ConsumerState<BlockUserDialog> createState() => _BlockUserDialogState();
}

class _BlockUserDialogState extends ConsumerState<BlockUserDialog> {
  bool _isProcessing = false;

  Future<void> _handleBlock() async {
    setState(() => _isProcessing = true);
    try {
      await ref.read(moderationServiceProvider).blockUser(widget.userId);
      if (!mounted) return;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.userName != null
                ? '${widget.userName} has been blocked. You will no longer be able to message this account.'
                : 'User has been blocked.',
          ),
          backgroundColor: AppDesignSystem.warmBrown,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not block this account. ${e.toString()}'),
          backgroundColor: AppDesignSystem.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayName = widget.userName ?? 'this user';

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Icon(Icons.block_outlined, color: AppDesignSystem.error, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Block $displayName',
              style: GoogleFonts.notoSerif(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppDesignSystem.warmBrown,
              ),
            ),
          ),
        ],
      ),
      content: Text(
        'Are you sure you want to block $displayName? You will no longer receive messages or see listings from them.',
        style: TextStyle(
          fontSize: 14,
          color: AppDesignSystem.warmBrown.withValues(alpha: 0.8),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isProcessing ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isProcessing ? null : _handleBlock,
          style: FilledButton.styleFrom(
            backgroundColor: AppDesignSystem.error,
            foregroundColor: Colors.white,
          ),
          child: _isProcessing
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : const Text('Block'),
        ),
      ],
    );
  }
}

