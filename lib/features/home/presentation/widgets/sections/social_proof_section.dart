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
            child: _buildTestmonialCard(context, testimonials[index], isMobile),
          );
        },
      ),
    );
  }

  Widget _buildTestmonialCard(
    BuildContext context,
    Map<String, dynamic> testimonial,
    bool isMobile,
  ) {
    return _TestimonialCardWidget(testimonial: testimonial, isMobile: isMobile);
  }
}

/// Animated testimonial card widget with hover effects
class _TestimonialCardWidget extends StatefulWidget {
  final Map<String, dynamic> testimonial;
  final bool isMobile;

  const _TestimonialCardWidget({
    required this.testimonial,
    required this.isMobile,
  });

  @override
  State<_TestimonialCardWidget> createState() => _TestimonialCardWidgetState();
}

class _TestimonialCardWidgetState extends State<_TestimonialCardWidget> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final customerName = widget.testimonial['customerName'] as String;
    final customerAvatar = widget.testimonial['customerAvatar'] as String;
    final rating = widget.testimonial['rating'] as double;
    final review = widget.testimonial['review'] as String;
    final productName = widget.testimonial['productName'] as String;
    final verified = widget.testimonial['verified'] as bool;
    final date = widget.testimonial['date'] as String;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: AppDesignSystem.animationFast,
        curve: Curves.easeOutCubic,
        transform:
            Matrix4.identity()
              ..setTranslationRaw(0.0, _isHovered ? -4.0 : 0.0, 0.0),
        padding: EdgeInsets.all(AppDesignSystem.spaceMD),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppDesignSystem.surface,
              _isHovered
                  ? AppDesignSystem.success.withValues(alpha: 0.02)
                  : AppDesignSystem.surface,
            ],
          ),
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
          border: Border.all(
            color:
                _isHovered
                    ? AppDesignSystem.success.withValues(alpha: 0.3)
                    : AppDesignSystem.outline.withValues(alpha: 0.1),
            width: _isHovered ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color:
                  _isHovered
                      ? AppDesignSystem.success.withValues(alpha: 0.1)
                      : Colors.black.withValues(alpha: 0.05),
              blurRadius: _isHovered ? 16 : 8,
              offset: Offset(0, _isHovered ? 6 : 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Decorative quote icon
            Container(
              padding: EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppDesignSystem.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
              ),
              child: Icon(
                Icons.format_quote,
                size: 16,
                color: AppDesignSystem.success,
              ),
            ),

            SizedBox(height: AppDesignSystem.spaceMD),

            // Customer info and rating
            Row(
              children: [
                // Avatar
                AnimatedContainer(
                  duration: AppDesignSystem.animationFast,
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppDesignSystem.success.withValues(alpha: 0.2),
                        AppDesignSystem.primary.withValues(alpha: 0.1),
                      ],
                    ),
                    shape: BoxShape.circle,
                    boxShadow:
                        _isHovered
                            ? [
                              BoxShadow(
                                color: AppDesignSystem.success.withValues(
                                  alpha: 0.2,
                                ),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ]
                            : [],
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
                              color: const Color(0xFF1DA1F2),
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
                  height: 1.5,
                  fontStyle: FontStyle.italic,
                ),
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
            ),

            SizedBox(height: AppDesignSystem.spaceSM),

            // Product reference with icon
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: AppDesignSystem.spaceSM,
                vertical: AppDesignSystem.spaceXS,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppDesignSystem.success.withValues(alpha: 0.08),
                    AppDesignSystem.surfaceVariant.withValues(alpha: 0.5),
                  ],
                ),
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.shopping_bag_outlined,
                    size: 12,
                    color: AppDesignSystem.success,
                  ),
                  SizedBox(width: AppDesignSystem.spaceXS),
                  Expanded(
                    child: Text(
                      'About: $productName',
                      style: AppDesignSystem.bodySmall.copyWith(
                        color: AppDesignSystem.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
