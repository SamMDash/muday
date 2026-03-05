import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/home/presentation/widgets/banners/banner_base.dart'
    show fetchDailySelection;

/// A unified banner that displays:
/// - Server-fetched product data when user is subscribed
/// - Subscription prompt when user is not subscribed
/// Uses warm cream Ethiopian styling with text left, image right
class SubscriptionBanner extends ConsumerStatefulWidget {
  final String? title;
  final String? message;

  const SubscriptionBanner({
    super.key,
    this.title,
    this.message,
  });

  @override
  ConsumerState<SubscriptionBanner> createState() => _SubscriptionBannerState();
}

class _SubscriptionBannerState extends ConsumerState<SubscriptionBanner> {
  final ProductService _productService = ProductService();
  dynamic _product;
  List<String> _images = [];

  @override
  void initState() {
    super.initState();
    _loadFeaturedProduct();
  }

  Future<void> _loadFeaturedProduct() async {
    try {
      final selection = await fetchDailySelection(
        _productService,
        'subscription_banner_featured',
        limit: 10,
      );
      final product = selection.product;
      if (product != null) {
        setState(() {
          _product = product;
          _images = (product.images as List<dynamic>?)?.cast<String>() ?? [];
        });
      }
    } catch (e) {
      // Silently fail - banner will show subscription prompt instead
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authServiceProvider);
    final isSubscribed = authState.user != null && !authState.pendingRegistrationFee;
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth <= 600;

    return Container(
      margin: EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: AppDesignSystem.warmCream,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
        boxShadow: [
          BoxShadow(
            color: AppDesignSystem.warmGold.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Main content area with text and image
          Padding(
            padding: EdgeInsets.all(AppDesignSystem.spaceMD),
            child: isMobile
                ? _buildMobileLayout(context, isSubscribed)
                : _buildDesktopLayout(context, isSubscribed),
          ),

          // Decorative Ethiopian pattern border
          _buildDecorativeBorder(),
        ],
      ),
    );
  }

  /// Mobile layout: stacked vertically
  Widget _buildMobileLayout(BuildContext context, bool isSubscribed) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _buildTextContent(isSubscribed),
        SizedBox(height: AppDesignSystem.spaceMD),
        _buildImage(isSubscribed, 120),
        SizedBox(height: AppDesignSystem.spaceMD),
        if (!isSubscribed) _buildButton(context),
      ],
    );
  }

  /// Desktop layout: text left, image right
  Widget _buildDesktopLayout(BuildContext context, bool isSubscribed) {
    return Row(
      children: [
        // Left side: text
        Expanded(
          flex: 3,
          child: Padding(
            padding: EdgeInsets.only(right: AppDesignSystem.spaceMD),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildTextContent(isSubscribed),
                if (!isSubscribed) ...[
                  SizedBox(height: AppDesignSystem.spaceLG),
                  _buildButton(context),
                ],
              ],
            ),
          ),
        ),

        // Right side: image
        Expanded(
          flex: 2,
          child: _buildImage(isSubscribed, 180),
        ),
      ],
    );
  }

  /// Text content based on subscription status
  Widget _buildTextContent(bool isSubscribed) {
    if (isSubscribed && _product != null) {
      // Show product details for subscribed users
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _product.name ?? 'Featured Product',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppDesignSystem.warmBrown,
              height: 1.3,
            ),
          ),
          SizedBox(height: AppDesignSystem.spaceSM),
          Text(
            _product.category ?? _product.brand ?? 'Authentic Ethiopian Product',
            style: TextStyle(
              fontSize: 14,
              color: AppDesignSystem.onSurfaceVariant,
              height: 1.5,
            ),
          ),
          if (_product.price != null) ...[
            SizedBox(height: AppDesignSystem.spaceSM),
            Text(
              'Price: ${_product.price} Br',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppDesignSystem.warmGold,
              ),
            ),
          ],
        ],
      );
    } else {
      // Show subscription prompt for non-subscribed users
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.title ?? 'Explore Authentic\nEthiopian Products',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppDesignSystem.warmBrown,
              height: 1.3,
            ),
          ),
          SizedBox(height: AppDesignSystem.spaceSM),
          Text(
            widget.message ?? 'Discover the culture of Ethiopia, buy authentic goods',
            style: TextStyle(
              fontSize: 14,
              color: AppDesignSystem.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ],
      );
    }
  }

  /// Become Member button (only shown when not subscribed)
  Widget _buildButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: () {
          context.push('/register');
        },
        style: FilledButton.styleFrom(
          backgroundColor: AppDesignSystem.warmBrown,
          foregroundColor: Colors.white,
          padding: EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
          ),
        ),
        child: Text(
          'Become a Member - \$10/Year',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  /// Image: local asset or product image
  Widget _buildImage(bool isSubscribed, double size) {
    String? imageUrl;
    if (isSubscribed && _images.isNotEmpty) {
      imageUrl = _images.first;
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppDesignSystem.warmGold,
          width: 3,
        ),
        boxShadow: [
          BoxShadow(
            color: AppDesignSystem.warmGold.withValues(alpha: 0.25),
            blurRadius: 12,
            spreadRadius: 2,
          ),
        ],
      ),
      child: ClipOval(
        child: imageUrl != null
            ? Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return _buildFallbackImage();
                },
              )
            : Image.asset(
                'assets/images/habesha_kemis/weg_design/weg_design_2.jpg',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return _buildFallbackImage();
                },
              ),
      ),
    );
  }

  /// Fallback icon when image fails to load
  Widget _buildFallbackImage() {
    return Container(
      color: AppDesignSystem.warmGoldLight,
      child: Icon(
        Icons.shopping_bag,
        size: 60,
        color: AppDesignSystem.warmBrown,
      ),
    );
  }

  /// Decorative Ethiopian pattern border
  Widget _buildDecorativeBorder() {
    return Column(
      children: [
        Container(
          height: 2,
          color: AppDesignSystem.warmGold,
        ),
        Container(
          height: 16,
          color: AppDesignSystem.warmGoldLight.withValues(alpha: 0.3),
          child: Row(
            children: List.generate(
              20,
              (index) => Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: index % 2 == 0
                        ? AppDesignSystem.warmGold
                        : AppDesignSystem.warmOcher,
                    border: Border.symmetric(
                      vertical: BorderSide(
                        color: Colors.white,
                        width: 0.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Container(
          height: 2,
          color: AppDesignSystem.warmGold,
        ),
      ],
    );
  }
}

/// A compact banner for bottom navigation or inline use
class SubscriptionPromptBar extends ConsumerWidget {
  final String? message;
  final bool showActions;

  const SubscriptionPromptBar({
    super.key,
    this.message,
    this.showActions = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authServiceProvider);
    final isLoggedInPendingPayment =
        authState.user != null && authState.pendingRegistrationFee;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppDesignSystem.spaceMD,
        vertical: AppDesignSystem.spaceSM,
      ),
      decoration: BoxDecoration(
        color: AppDesignSystem.warmCream,
        border: Border(
          top: BorderSide(color: AppDesignSystem.warmGold, width: 3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.lock_outline,
            size: 20,
            color: AppDesignSystem.warmBrown,
          ),
          SizedBox(width: AppDesignSystem.spaceSM),
          Expanded(
            child: Text(
              message ?? 'Preview mode • Become a Member to unlock full access',
              style: AppDesignSystem.bodyMedium.copyWith(
                color: AppDesignSystem.warmBrown,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (showActions) ...[
            if (!isLoggedInPendingPayment) ...[
              TextButton(
                onPressed: () => context.push('/login'),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppDesignSystem.spaceSM,
                  ),
                ),
                child: Text(
                  'Login',
                  style: AppDesignSystem.labelMedium.copyWith(
                    color: AppDesignSystem.warmBrown,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(width: AppDesignSystem.spaceXS),
            ],
            FilledButton(
              onPressed: () => context.push(
                isLoggedInPendingPayment ? '/registration-fee' : '/register',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppDesignSystem.warmBrown,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(
                  horizontal: AppDesignSystem.spaceMD,
                ),
              ),
              child: Text(
                isLoggedInPendingPayment ? 'Subscribe' : 'Join - \$10/Year',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
