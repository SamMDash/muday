import 'package:flutter/material.dart';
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

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Form title
          Text(
            _isEditing ? 'Edit Your Review' : 'Write a Review',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 24.0),

          // Rating stars
          Text('Your Rating', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8.0),
          _buildRatingSelector(theme),

          const SizedBox(height: 24.0),

          // Review title field
          TextFormField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Review Title',
              hintText: 'Summarize your experience',
              border: OutlineInputBorder(),
            ),
            textCapitalization: TextCapitalization.sentences,
            maxLength: 100,
            enabled: !_isSubmitting,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter a title';
              }
              if (value.trim().length < 3) {
                return 'Title must be at least 3 characters';
              }
              return null;
            },
          ),

          const SizedBox(height: 16.0),

          // Review comment field
          TextFormField(
            controller: _commentController,
            decoration: const InputDecoration(
              labelText: 'Your Review',
              hintText: 'Share your experience with this product',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
            textCapitalization: TextCapitalization.sentences,
            maxLines: 5,
            maxLength: 1000,
            enabled: !_isSubmitting,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter your review';
              }
              if (value.trim().length < 10) {
                return 'Review must be at least 10 characters';
              }
              return null;
            },
          ),

          const SizedBox(height: 24.0),

          // Submit button
          Center(
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submitForm,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16.0),
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                ),
                child:
                    _isSubmitting
                        ? const SizedBox(
                          height: 20.0,
                          width: 20.0,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.0,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                        : Text(
                          _isEditing ? 'Update Review' : 'Submit Review',
                          style: const TextStyle(fontSize: 16.0),
                        ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Build the star rating selector
  Widget _buildRatingSelector(ThemeData theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (index) {
        final starPosition = index + 1;
        return GestureDetector(
          onTap:
              _isSubmitting
                  ? null
                  : () => setState(() => _rating = starPosition.toDouble()),
          child: Padding(
            padding: const EdgeInsets.all(4.0),
            child: Icon(
              _rating >= starPosition ? Icons.star : Icons.star_border,
              color:
                  _rating >= starPosition ? Colors.amber : theme.disabledColor,
              size: 36.0,
            ),
          ),
        );
      }),
    );
  }
}
