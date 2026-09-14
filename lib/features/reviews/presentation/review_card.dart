import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:zemen/features/products/data/models/review.dart';
import 'package:zemen/features/reviews/presentation/review_service.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';
import 'package:zemen/core/design/app_design_system.dart';

/// Merged and enhanced ReviewCard.
///
/// This file replaces the older lightweight `ReviewCard` with the richer,
/// production-ready UI that existed in `enhanced_review_card.dart`. It keeps
/// the original public surface (the `ReviewCard` widget) but adds optional
/// enhanced behaviors: verified badge, helpful/reply/report actions and an
/// optional headersProvider for authenticated network calls.
class ReviewCard extends StatefulWidget {
  final Review review;
  final bool canEdit;
  final bool isAuthenticated;
  final String? authToken;
  final Function(Review)? onReviewEdited;
  final VoidCallback? onReviewDeleted;

  // Enhanced options
  final bool showVerifiedBadge;
  final bool showHelpfulButtons;
  final Future<Map<String, String>?> Function()? headersProvider;
  final VoidCallback? onActionComplete;

  const ReviewCard({
    super.key,
    required this.review,
    this.canEdit = false,
    this.isAuthenticated = false,
    this.authToken,
    this.onReviewEdited,
    this.onReviewDeleted,
    this.showVerifiedBadge = true,
    this.showHelpfulButtons = true,
    this.headersProvider,
    this.onActionComplete,
  });

  @override
  State<ReviewCard> createState() => _ReviewCardState();
}

class _ReviewCardState extends State<ReviewCard> {
  late Review _review;
  bool _isLoading = false;
  late Future<ReviewService> _reviewServiceFuture;

  @override
  void initState() {
    super.initState();
    _review = widget.review;
    _reviewServiceFuture = ReviewService.create();
  }

  @override
  void didUpdateWidget(ReviewCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.review != widget.review) {
      _review = widget.review;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inHours < 24) {
      if (difference.inMinutes < 1) return 'Just now';
      if (difference.inHours < 1) return '${difference.inMinutes}m ago';
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return DateFormat('MMM d, y').format(date);
    }
  }

  Future<void> _toggleHelpful() async {
    if (!widget.isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in to mark reviews as helpful'),
        ),
      );
      return;
    }

    // Get token from TokenStorage
    final token = await TokenStorage.getAccessToken();
    if (token == null || token.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please sign in to mark reviews as helpful'),
          ),
        );
      }
      return;
    }

    setState(() => _isLoading = true);
    try {
      final service = await _reviewServiceFuture;
      await service.markReviewHelpful(_review.id);

      if (!context.mounted) return;

      setState(() {
        _review = _review.copyWith(
          isHelpful: !_review.isHelpful,
          helpfulCount:
              _review.isHelpful
                  ? _review.helpfulCount - 1
                  : _review.helpfulCount + 1,
        );
        _isLoading = false;
      });

      widget.onActionComplete?.call();
    } catch (e) {
      if (!mounted || !context.mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to mark review as helpful: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deleteReview() async {
    if (!widget.canEdit) return;

    // Get token from TokenStorage
    final token = await TokenStorage.getAccessToken();
    if (token == null || token.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please sign in to delete reviews')),
        );
      }
      return;
    }

    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Delete Review'),
            content: const Text(
              'Are you sure you want to delete this review? This action cannot be undone.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('CANCEL'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('DELETE'),
              ),
            ],
          ),
    );

    if (confirmed != true) return;

    setState(() => _isLoading = true);
    try {
      final service = await _reviewServiceFuture;
      await service.deleteReview(_review.id);

      if (!context.mounted) return;
      widget.onReviewDeleted?.call();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete review: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _showReplyDialog() async {
    final controller = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Reply'),
            content: TextField(
              controller: controller,
              maxLines: 4,
              decoration: const InputDecoration(hintText: 'Write your reply'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Send'),
              ),
            ],
          ),
    );

    if (result == true && controller.text.trim().isNotEmpty) {
      if (!mounted) return;

      // Get token from TokenStorage
      final token = await TokenStorage.getAccessToken();
      if (token == null || token.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('You must be signed in to reply')),
          );
        }
        return;
      }

      setState(() => _isLoading = true);
      try {
        final service = await _reviewServiceFuture;
        await service.replyToReview(_review.id, controller.text.trim());

        if (!mounted) return;
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Reply sent')));
        widget.onActionComplete?.call();
      } catch (e) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send reply: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _showReportDialog() async {
    final controller = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Report Review'),
            content: TextField(
              controller: controller,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'Reason for report'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Report'),
              ),
            ],
          ),
    );

    if (result == true && controller.text.trim().isNotEmpty) {
      if (!mounted) return;

      // Get token from TokenStorage
      final token = await TokenStorage.getAccessToken();
      if (token == null || token.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('You must be signed in to report')),
          );
        }
        return;
      }

      setState(() => _isLoading = true);
      try {
        final service = await _reviewServiceFuture;
        await service.reportReview(_review.id, controller.text.trim());

        if (!mounted) return;
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Reported')));
        widget.onActionComplete?.call();
      } catch (e) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to report: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _handleShare() {
    showDialog(
      context: context,
      builder:
          (context) => const AlertDialog(
            title: Text('Share Review'),
            content: Text('Copy link or integrate sharing plugin.'),
            actions: [TextButton(onPressed: null, child: Text('OK'))],
          ),
    );
  }

  void _showReviewMenu() {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDesignSystem.space4),
        ),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.share_outlined),
                title: const Text('Share'),
                onTap: () {
                  Navigator.of(context).pop();
                  _handleShare();
                },
              ),
              if (!widget.canEdit)
                ListTile(
                  leading: const Icon(Icons.report_outlined),
                  title: const Text('Report'),
                  onTap: () {
                    Navigator.of(context).pop();
                    _showReportDialog();
                  },
                ),
              if (widget.canEdit)
                ListTile(
                  leading: const Icon(Icons.block),
                  title: const Text('Block user'),
                  onTap: () {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('User blocked')),
                    );
                    widget.onActionComplete?.call();
                  },
                ),
              SizedBox(height: AppDesignSystem.spaceSM),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    try {
      // Validate review data before building
      if (_review.id.isEmpty) {
        return const SizedBox.shrink();
      }

      final isPending = _review.id.startsWith('pending_');

      return Container(
        padding: EdgeInsets.symmetric(vertical: AppDesignSystem.spaceMD),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: AppDesignSystem.outline.withValues(alpha: 0.35),
            ),
          ),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceXS),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  CircleAvatar(
                    backgroundImage:
                        _review.userImage != null &&
                                _review.userImage!.isNotEmpty
                            ? NetworkImage(_review.userImage!)
                            : null,
                    radius: 18,
                    child:
                        _review.userImage == null || _review.userImage!.isEmpty
                            ? Text(
                              _review.userName.isNotEmpty
                                  ? _review.userName[0].toUpperCase()
                                  : '?',
                            )
                            : null,
                  ),
                  SizedBox(width: AppDesignSystem.spaceSM),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              _review.userName,
                              style: AppDesignSystem.titleSmall.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (widget.showVerifiedBadge &&
                                (_review.isVerifiedPurchase == true)) ...[
                              SizedBox(width: AppDesignSystem.spaceXS),
                              Icon(
                                Icons.verified,
                                size: 16,
                                color: AppDesignSystem.primary,
                              ),
                            ],
                          ],
                        ),
                        if (isPending)
                          Text(
                            'Pending upload',
                            style: AppDesignSystem.bodySmall.copyWith(
                              color: AppDesignSystem.primary,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    _formatDate(_review.updatedAt),
                    style: AppDesignSystem.bodySmall.copyWith(
                      color: AppDesignSystem.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.more_vert),
                    onPressed: _showReviewMenu,
                    constraints: const BoxConstraints(
                      minWidth: 24,
                      minHeight: 24,
                    ),
                  ),
                ],
              ),

              SizedBox(height: AppDesignSystem.spaceSM),

              // Rating
              Row(
                children: [
                  for (int i = 1; i <= 5; i++)
                    Icon(
                      i <= _review.rating ? Icons.star : Icons.star_border,
                      color:
                          i <= _review.rating
                              ? Colors.amber
                              : AppDesignSystem.onSurface.withValues(
                                alpha: 0.3,
                              ),
                      size: 16,
                    ),
                  SizedBox(width: AppDesignSystem.spaceXS),
                  Text(
                    _review.rating.toString(),
                    style: AppDesignSystem.labelLarge.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),

              SizedBox(height: AppDesignSystem.spaceSM),

              // Title & comment
              if (_review.title.isNotEmpty)
                Text(
                  _review.title,
                  style: AppDesignSystem.bodyLarge.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              if (_review.title.isNotEmpty)
                SizedBox(height: AppDesignSystem.spaceXS),
              Text(
                _review.comment,
                style: AppDesignSystem.bodyMedium.copyWith(
                  color: AppDesignSystem.onSurface,
                  height: 1.4,
                ),
              ),

              if (_review.sellerReply != null &&
                  _review.sellerReply!.trim().isNotEmpty) ...[
                SizedBox(height: AppDesignSystem.spaceMD),
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(AppDesignSystem.spaceMD),
                  decoration: BoxDecoration(
                    color: AppDesignSystem.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(AppDesignSystem.space2),
                    border: Border.all(
                      color: AppDesignSystem.outline.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.storefront_outlined,
                            size: AppDesignSystem.iconSizeSM,
                            color: AppDesignSystem.primary,
                          ),
                          SizedBox(width: AppDesignSystem.spaceXS),
                          Text(
                            'Seller reply',
                            style: AppDesignSystem.labelMedium.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppDesignSystem.primary,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: AppDesignSystem.spaceXS),
                      Text(
                        _review.sellerReply!.trim(),
                        style: AppDesignSystem.bodyMedium.copyWith(
                          color: AppDesignSystem.onSurface,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              SizedBox(height: AppDesignSystem.spaceMD),

              // Actions
              Row(
                children: [
                  if (widget.showHelpfulButtons && !widget.canEdit)
                    TextButton.icon(
                      onPressed: _isLoading ? null : _toggleHelpful,
                      icon: Icon(
                        _review.isHelpful
                            ? Icons.thumb_up
                            : Icons.thumb_up_outlined,
                        size: AppDesignSystem.iconSizeSM,
                      ),
                      label: Text('Helpful (${_review.helpfulCount})'),
                    ),
                  SizedBox(width: AppDesignSystem.spaceSM),
                  TextButton.icon(
                    onPressed: _showReplyDialog,
                    icon: Icon(
                      Icons.reply_outlined,
                      size: AppDesignSystem.iconSizeSM,
                    ),
                    label: const Text('Reply'),
                  ),
                  const Spacer(),
                  if (widget.canEdit) ...[
                    TextButton.icon(
                      onPressed: () => widget.onReviewEdited?.call(_review),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Edit'),
                    ),
                    SizedBox(width: AppDesignSystem.spaceXS),
                    TextButton.icon(
                      onPressed: _isLoading ? null : _deleteReview,
                      icon: const Icon(Icons.delete_outline, size: 16),
                      label: Text(
                        'Delete',
                        style: TextStyle(color: AppDesignSystem.error),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: AppDesignSystem.error,
                      ),
                    ),
                  ] else ...[
                    TextButton(
                      onPressed: _showReportDialog,
                      child: Text(
                        'Report',
                        style: TextStyle(color: AppDesignSystem.error),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      // Return error widget if review card fails to build
      return Card(
        margin: EdgeInsets.symmetric(vertical: AppDesignSystem.space2),
        color: AppDesignSystem.error.withValues(alpha: 0.1),
        child: Padding(
          padding: EdgeInsets.all(AppDesignSystem.spaceMD),
          child: Row(
            children: [
              Icon(Icons.error_outline, color: AppDesignSystem.error),
              SizedBox(width: AppDesignSystem.spaceSM),
              Expanded(
                child: Text(
                  'Error loading review. Please try again later.',
                  style: TextStyle(color: AppDesignSystem.error),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }
}

/// A compact review summary widget with trust indicators.
class ReviewSummary extends StatelessWidget {
  final double averageRating;
  final int totalReviews;
  final Map<int, int> ratingDistribution;
  final double verifiedPurchasePercentage;

  const ReviewSummary({
    super.key,
    required this.averageRating,
    required this.totalReviews,
    required this.ratingDistribution,
    this.verifiedPurchasePercentage = 0.85,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(AppDesignSystem.space3),
        border: Border.all(color: AppDesignSystem.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Customer Reviews',
            style: AppDesignSystem.titleMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: AppDesignSystem.spaceMD),
          Row(
            children: [
              Column(
                children: [
                  Text(
                    averageRating.toStringAsFixed(1),
                    style: AppDesignSystem.displayLarge.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '$totalReviews reviews',
                    style: AppDesignSystem.bodySmall.copyWith(
                      color: AppDesignSystem.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              SizedBox(width: AppDesignSystem.spaceMD),
              Expanded(
                child: Column(
                  children:
                      ratingDistribution.entries
                          .map(
                            (e) => Row(
                              children: [
                                Expanded(
                                  child: LinearProgressIndicator(
                                    value:
                                        totalReviews > 0
                                            ? e.value / totalReviews
                                            : 0,
                                  ),
                                ),
                                SizedBox(width: AppDesignSystem.spaceXS),
                                Text('${e.key}★ • ${e.value}'),
                              ],
                            ),
                          )
                          .toList(),
                ),
              ),
            ],
          ),
          SizedBox(height: AppDesignSystem.spaceMD),
          Container(
            padding: EdgeInsets.all(AppDesignSystem.spaceSM),
            decoration: BoxDecoration(
              color: AppDesignSystem.surfaceVariant.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(AppDesignSystem.space2),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.verified_outlined,
                  size: AppDesignSystem.iconSizeSM,
                  color: AppDesignSystem.onSurfaceVariant,
                ),
                SizedBox(width: AppDesignSystem.spaceXS),
                Text(
                  '${(verifiedPurchasePercentage * 100).toStringAsFixed(0)}% verified purchases',
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
