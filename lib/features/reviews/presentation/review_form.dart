import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/products/data/models/review.dart';
import 'package:zemen/features/reviews/presentation/review_service.dart';

/// A modern form for submitting or editing product reviews
/// Features:
/// - Star rating selector with animations
/// - Title and comment validation
/// - Loading states and error handling
/// - Modern UI with AppDesignSystem
class ReviewForm extends StatefulWidget {
  /// Product ID being reviewed
  final String productId;

  /// Current user's authentication token
  final String authToken;

  /// Optional existing review to edit (null for new review)
  final Review? existingReview;

  /// Callback when review is submitted
  final Function(Review) onReviewSubmitted;

  /// Constructor
  const ReviewForm({
    super.key,
    required this.productId,
    required this.authToken,
    required this.onReviewSubmitted,
    this.existingReview,
  });

  @override
  ReviewFormState createState() => ReviewFormState();
}

class ReviewFormState extends State<ReviewForm> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _commentController = TextEditingController();

  ReviewService? _reviewService;

  double _rating = 0.0;
  bool _isSubmitting = false;

  bool get _isEditing => widget.existingReview != null;

  @override
  void initState() {
    super.initState();

    // Initialize the ReviewService asynchronously
    ReviewService.create().then((service) {
      if (!mounted) return;
      setState(() {
        _reviewService = service;
      });
    });

    // Pre-populate form if editing an existing review
    if (_isEditing) {
      _titleController.text = widget.existingReview!.title;
      _commentController.text = widget.existingReview!.comment;
      _rating = widget.existingReview!.rating;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  /// Submit the form
  Future<void> _submitForm() async {
    // Validate form
    if (_formKey.currentState?.validate() != true) return;

    // Ensure rating is selected
    if (_rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a rating'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final reviewService = _reviewService ?? await ReviewService.create();
      _reviewService ??= reviewService;
      Review review;

      // Either edit existing review or submit new one
      if (_isEditing) {
        await reviewService.editReview(
          reviewId: widget.existingReview!.id,
          title: _titleController.text,
          comment: _commentController.text,
          rating: _rating,
          token: widget.authToken,
        );
        review = widget.existingReview!.copyWith(
          title: _titleController.text,
          comment: _commentController.text,
          rating: _rating,
        );
      } else {
        review = await reviewService.submitReview(
          productId: widget.productId,
          title: _titleController.text,
          comment: _commentController.text,
          rating: _rating,
        );
      }

      // Reset form if not editing
      if (!_isEditing) {
        _titleController.clear();
        _commentController.clear();
        _rating = 0.0;
      }

      // Check if widget is still mounted before updating state or using context
      if (!mounted) return;

      setState(() {
        _isSubmitting = false;
      });

      // Notify parent with new review
      widget.onReviewSubmitted(review);

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Your review has been updated!'
                : 'Thank you for your review!',
          ),
          backgroundColor: Colors.green,
        ),
      );

      // Close the form if editing (likely in a dialog/bottom sheet)
      if (_isEditing) {
        if (!mounted) return;
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSubmitting = false;
      });

      // Parse the error message
      String errorMessage = e.toString();

      // Check if it's a duplicate review error
      if (errorMessage.contains('already reviewed')) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'You have already reviewed this product. You can edit your existing review instead.',
            ),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: 'OK',
              textColor: Colors.white,
              onPressed: () {},
            ),
          ),
        );
      } else {
        // Show generic error message with details
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage.replaceAll('Exception: ', '')),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(11),
      borderSide: BorderSide(color: AppDesignSystem.border));
    return Form(key: _formKey, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(_isEditing ? 'Edit your review' : 'Write a review',
        style: AppDesignSystem.titleMedium.copyWith(fontWeight: FontWeight.w700, color: AppDesignSystem.heading)),
      const SizedBox(height: 5),
      Text(
        'Reviews are community-submitted and are not verified purchases. Share an honest account of your experience with this product.',
        style: AppDesignSystem.bodySmall.copyWith(color: AppDesignSystem.onSurfaceVariant, height: 1.4),
      ),
      const SizedBox(height: 13),
      Text('Your rating', style: AppDesignSystem.labelMedium.copyWith(
        color: AppDesignSystem.onSurfaceVariant, fontWeight: FontWeight.w600)),
      const SizedBox(height: 4),
      _buildRatingSelector(theme),
      const SizedBox(height: 13),
      TextFormField(controller: _titleController,
        decoration: InputDecoration(labelText: 'Review title', hintText: 'Summarize your experience',
          border: border, enabledBorder: border, focusedBorder: border.copyWith(
            borderSide: BorderSide(color: AppDesignSystem.primary, width: 1.4)),
          isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12)),
        style: AppDesignSystem.bodyMedium.copyWith(color: AppDesignSystem.heading),
        textCapitalization: TextCapitalization.sentences, maxLength: 100, enabled: !_isSubmitting,
        validator: (value) => value == null || value.trim().length < 3 ? 'Enter at least 3 characters' : null),
      const SizedBox(height: 8),
      TextFormField(controller: _commentController,
        decoration: InputDecoration(labelText: 'Your review',
          hintText: 'Share what you liked and what other buyers should know',
          border: border, enabledBorder: border, focusedBorder: border.copyWith(
            borderSide: BorderSide(color: AppDesignSystem.primary, width: 1.4)),
          alignLabelWithHint: true, isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12)),
        style: AppDesignSystem.bodyMedium.copyWith(color: AppDesignSystem.heading, height: 1.45),
        textCapitalization: TextCapitalization.sentences, maxLines: 4, maxLength: 1000, enabled: !_isSubmitting,
        validator: (value) => value == null || value.trim().length < 10 ? 'Enter at least 10 characters' : null),
      const SizedBox(height: 13),
      SizedBox(width: double.infinity, height: 42,
        child: FilledButton(onPressed: _isSubmitting ? null : _submitForm,
          style: FilledButton.styleFrom(backgroundColor: theme.colorScheme.primary,
            foregroundColor: theme.colorScheme.onPrimary, elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
            textStyle: AppDesignSystem.labelMedium.copyWith(fontWeight: FontWeight.w700)),
          child: _isSubmitting ? const SizedBox(width: 17, height: 17,
            child: CircularProgressIndicator(strokeWidth: 2))
            : Text(_isEditing ? 'Update review' : 'Post review'))),
    ]));
  }

  Widget _buildRatingSelector(ThemeData theme) => Row(children: List.generate(5, (index) {
    final starPosition = index + 1;
    return IconButton(visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      padding: const EdgeInsets.all(4),
      onPressed: _isSubmitting ? null : () => setState(() => _rating = starPosition.toDouble()),
      icon: Icon(_rating >= starPosition ? Icons.star_rounded : Icons.star_outline_rounded,
        color: _rating >= starPosition ? const Color(0xFFE0A33C) : theme.disabledColor, size: 25));
  }));
}
