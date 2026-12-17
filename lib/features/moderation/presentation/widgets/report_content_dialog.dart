import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/moderation/data/models/report_model.dart';
import 'package:zemen/features/moderation/services/moderation_service.dart';

/// Shows a dialog allowing users to flag / report objectionable content or users.
/// Complies with Apple App Store Guideline 1.2 and Google Play UGC policies.
Future<bool?> showReportContentDialog(
  BuildContext context, {
  required String targetId,
  required ReportContentType contentType,
  String? contentTitle,
}) {
  return showDialog<bool>(
    context: context,
    builder: (context) => ReportContentDialog(
      targetId: targetId,
      contentType: contentType,
      contentTitle: contentTitle,
    ),
  );
}

class ReportContentDialog extends ConsumerStatefulWidget {
  final String targetId;
  final ReportContentType contentType;
  final String? contentTitle;

  const ReportContentDialog({
    super.key,
    required this.targetId,
    required this.contentType,
    this.contentTitle,
  });

  @override
  ConsumerState<ReportContentDialog> createState() => _ReportContentDialogState();
}

class _ReportContentDialogState extends ConsumerState<ReportContentDialog> {
  ReportReason _selectedReason = ReportReason.inappropriateContent;
  final TextEditingController _detailsController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  String get _contentTypeName {
    switch (widget.contentType) {
      case ReportContentType.product:
        return 'Product';
      case ReportContentType.chatMessage:
        return 'Message';
      case ReportContentType.user:
        return 'User';
      case ReportContentType.seller:
        return 'Seller';
      case ReportContentType.review:
        return 'Review';
    }
  }

  Future<void> _handleSubmit() async {
    final authState = ref.read(authServiceProvider);
    final reporterId = authState.user?.id;
    if (reporterId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to submit a content report.')),
      );
      return;
    }
    if (widget.targetId.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This content cannot be reported right now.')),
      );
      return;
    }
    setState(() => _isSubmitting = true);

    final report = ContentReport(
      reporterId: reporterId,
      targetId: widget.targetId,
      contentType: widget.contentType,
      reason: _selectedReason,
      details: _detailsController.text.trim().isEmpty ? null : _detailsController.text.trim(),
    );

    final success = await ref.read(moderationServiceProvider).submitReport(report);

    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (ref.read(authServiceProvider).user?.id != reporterId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your account changed. Please reopen the report and try again.')),
      );
      return;
    }

    Navigator.of(context).pop(success);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Thank you. Your report has been submitted for moderation review.'
              : 'Unable to submit report. Please try again.',
        ),
        backgroundColor: success ? Colors.green : Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Icon(Icons.flag_outlined, color: AppDesignSystem.error, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Report $_contentTypeName',
              style: GoogleFonts.notoSerif(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppDesignSystem.warmBrown,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.contentTitle != null) ...[
              Text(
                'Reporting: "${widget.contentTitle}"',
                style: TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: AppDesignSystem.warmBrown.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              'Why are you reporting this content?',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppDesignSystem.warmBrown,
              ),
            ),
            const SizedBox(height: 8),
            ...ReportReason.values.map((reason) {
              return RadioListTile<ReportReason>(
                dense: true,
                contentPadding: EdgeInsets.zero,
                activeColor: AppDesignSystem.warmGold,
                title: Text(
                  reason.displayName,
                  style: const TextStyle(fontSize: 13),
                ),
                value: reason,
                // ignore: deprecated_member_use
                groupValue: _selectedReason,
                // ignore: deprecated_member_use
                onChanged: _isSubmitting
                    ? null
                    : (val) {
                        if (val != null) setState(() => _selectedReason = val);
                      },
              );
            }),
            const SizedBox(height: 8),
            TextField(
              controller: _detailsController,
              maxLines: 3,
              enabled: !_isSubmitting,
              decoration: InputDecoration(
                hintText: 'Additional details (optional)...',
                hintStyle: TextStyle(
                  fontSize: 12,
                  color: AppDesignSystem.warmBrown.withValues(alpha: 0.4),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(
                    color: AppDesignSystem.warmGold.withValues(alpha: 0.3),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSubmitting ? null : _handleSubmit,
          style: FilledButton.styleFrom(
            backgroundColor: AppDesignSystem.error,
            foregroundColor: Colors.white,
          ),
          child: _isSubmitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : const Text('Submit Report'),
        ),
      ],
    );
  }
}
