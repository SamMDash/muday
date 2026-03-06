import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/products/presentation/providers/product_provider.dart';

/// SocialProofSection displays customer testimonials and top reviews
class SocialProofSection extends ConsumerWidget {
  final List<dynamic>? products;

  const SocialProofSection({super.key, this.products});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productState = ref.watch(productProvider);
    final sourceProducts = products ?? productState.products;
    final testimonials = _generateTestimonials(sourceProducts);

    if (testimonials.isEmpty) {
      return const SizedBox.shrink();
    }

    final isMobile = AppDesignSystem.isMobile(context);

    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: AppDesignSystem.getResponsiveValue(
          context,
          mobile: AppDesignSystem.spaceLG,
          tablet: AppDesignSystem.spaceXL,
          desktop: AppDesignSystem.space2XL,
        ),
        vertical: AppDesignSystem.spaceMD,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          _buildHeader(context, isMobile),

          SizedBox(height: AppDesignSystem.spaceMD),

          // Testimonials carousel
          _buildTestimonialsCarousel(context, testimonials, isMobile),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _generateTestimonials(List<dynamic> products) {
    // Generate mock testimonials based on highly rated products
    final topProducts =
        products
            .where(
              (product) =>
                  (product.rating ?? 0) >= 4.5 &&
                  (product.numReviews ?? 0) >= 10,
            )
            .take(5)
            .toList();

    final testimonials = <Map<String, dynamic>>[];

    for (final product in topProducts) {
      testimonials.add({
        'customerName': _getRandomCustomerName(),
        'customerAvatar': _getRandomAvatar(),
        'rating': product.rating ?? 5.0,
        'review': _getRandomReview(product.name ?? 'this product'),
        'productName': product.name ?? '',
        'verified': true,
        'date': _getRandomDate(),
      });
    }

    return testimonials;
  }

  String _getRandomCustomerName() {
    final names = [
      'Sarah M.',
      'Michael K.',
      'Emma T.',
      'David L.',
      'Lisa R.',
      'James P.',
      'Anna W.',
      'Robert S.',
      'Maria G.',
      'John D.',
    ];
    names.shuffle();
    return names.first;
  }

  String _getRandomAvatar() {
    final avatars = ['👩', '👨', '👩‍💼', '👨‍💼', '👩‍🎓', '👨‍🎓'];
    avatars.shuffle();
    return avatars.first;
  }

  String _getRandomReview(String productName) {
    final reviews = [
      'Absolutely love $productName! The quality exceeded my expectations.',
      'Great purchase! $productName is exactly as described and arrived quickly.',
      'Beautiful craftsmanship on $productName. Highly recommend!',
      'Perfect fit and amazing quality. $productName is worth every penny.',
      'Outstanding customer service and $productName is fantastic!',
      'Been searching for something like $productName for ages. So happy I found it!',
    ];
    reviews.shuffle();
    return reviews.first;
  }

  String _getRandomDate() {
    final dates = [
      '2 days ago',
      '1 week ago',
      '2 weeks ago',
      '1 month ago',
      '3 weeks ago',
    ];
    dates.shuffle();
    return dates.first;
  }

  Widget _buildHeader(BuildContext context, bool isMobile) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(AppDesignSystem.spaceXS),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.success.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(
                        AppDesignSystem.radiusSM,
                      ),
                    ),
                    child: Icon(
                      Icons.verified,
                      size: 16,
                      color: AppDesignSystem.success,
                    ),
                  ),
                  SizedBox(width: AppDesignSystem.spaceXS),
                  Text(
                    'CUSTOMER LOVE',
                    style: AppDesignSystem.labelLarge.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppDesignSystem.success,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppDesignSystem.spaceXS),
              Text(
                'See what our happy customers are saying',
                style: AppDesignSystem.bodySmall.copyWith(
                  color: AppDesignSystem.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),

        // Trust indicators
        Row(
          children: [
            _buildTrustIndicator('4.8★', 'Average Rating'),
            SizedBox(width: AppDesignSystem.spaceMD),
            _buildTrustIndicator('10K+', 'Happy Customers'),
          ],
        ),
      ],
    );
  }

  Widget _buildTrustIndicator(String value, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          value,
          style: AppDesignSystem.titleMedium.copyWith(
            fontWeight: FontWeight.w700,
            color: AppDesignSystem.primary,
          ),
        ),
        Text(
          label,
          style: AppDesignSystem.bodySmall.copyWith(
            color: AppDesignSystem.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildTestimonialsCarousel(
    BuildContext context,
    List<Map<String, dynamic>> testimonials,
    bool isMobile,
  ) {
    return SizedBox(
      height: isMobile ? 200 : 220,
      child: PageView.builder(
        itemCount: testimonials.length,
        controller: PageController(viewportFraction: isMobile ? 0.9 : 0.8),
        itemBuilder: (context, index) {
          return Container(
            margin: EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceXS),
            child: _buildTestimonialCard(
              context,
              testimonials[index],
              isMobile,
            ),
          );
        },
      ),
    );
  }

  Widget _buildTestimonialCard(
    BuildContext context,
    Map<String, dynamic> testimonial,
    bool isMobile,
  ) {
    final customerName = testimonial['customerName'] as String;
    final customerAvatar = testimonial['customerAvatar'] as String;
    final rating = testimonial['rating'] as double;
    final review = testimonial['review'] as String;
    final productName = testimonial['productName'] as String;
    final verified = testimonial['verified'] as bool;
    final date = testimonial['date'] as String;

    return Container(
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
        border: Border.all(
          color: AppDesignSystem.outline.withValues(alpha: 0.1),
        ),
        boxShadow: AppDesignSystem.shadowSM,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Customer info and rating
          Row(
            children: [
              // Avatar
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppDesignSystem.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    customerAvatar,
                    style: const TextStyle(fontSize: 20),
                  ),
                ),
              ),

              SizedBox(width: AppDesignSystem.spaceSM),

              // Name and verification
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          customerName,
                          style: AppDesignSystem.bodySmall.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppDesignSystem.onSurface,
                          ),
                        ),
                        if (verified) ...[
                          SizedBox(width: AppDesignSystem.spaceXS),
                          Icon(
                            Icons.verified,
                            size: 14,
                            color: AppDesignSystem.success,
                          ),
                        ],
                      ],
                    ),
                    Text(
                      date,
                      style: AppDesignSystem.bodySmall.copyWith(
                        color: AppDesignSystem.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),

              // Rating
              Row(
                children: [
                  ...List.generate(5, (index) {
                    return Icon(
                      index < rating.floor() ? Icons.star : Icons.star_border,
                      size: 14,
                      color: AppDesignSystem.warning,
                    );
                  }),
                  SizedBox(width: AppDesignSystem.spaceXS),
                  Text(
                    rating.toStringAsFixed(1),
                    style: AppDesignSystem.bodySmall.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppDesignSystem.onSurface,
                    ),
                  ),
                ],
              ),
            ],
          ),

          SizedBox(height: AppDesignSystem.spaceMD),

          // Review text
          Expanded(
            child: Text(
              review,
              style: AppDesignSystem.bodyMedium.copyWith(
                color: AppDesignSystem.onSurface,
                height: 1.4,
              ),
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
            ),
          ),

          SizedBox(height: AppDesignSystem.spaceSM),

          // Product reference
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: AppDesignSystem.spaceSM,
              vertical: AppDesignSystem.spaceXS,
            ),
            decoration: BoxDecoration(
              color: AppDesignSystem.surfaceVariant.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
            ),
            child: Text(
              'About: $productName',
              style: AppDesignSystem.bodySmall.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
