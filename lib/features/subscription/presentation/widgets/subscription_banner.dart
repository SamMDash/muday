import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/home/presentation/widgets/banners/banner_base.dart'
    show fetchDailySelection;
import 'package:zemen/shared/widgets/auth_action_buttons.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import 'package:zemen/shared/widgets/error_boundary_image.dart';

/// A unified banner that displays:
/// - Server-fetched product data when user is subscribed
/// - Subscription prompt when user is not subscribed
/// Uses warm cream Ethiopian styling with text left, image right
class SubscriptionBanner extends ConsumerStatefulWidget {
  final String? title;
  final String? message;

  const SubscriptionBanner({super.key, this.title, this.message});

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
    final isSubscribed =
        authState.user != null && !authState.pendingRegistrationFee;
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth <= 600;
    final isTablet = screenWidth > 600 && screenWidth <= 1024;

    // Fixed heights for better visual hierarchy
    double height;
    if (isMobile) {
      height = 320;
    } else if (isTablet) {
      height = 340;
    } else {
      height = 380;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          margin: EdgeInsets.all(AppDesignSystem.spaceMD),
          height: height,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
            border: Border.all(
              color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              // Main content area with text left, image right (always)
              Expanded(child: _buildLayout(context, isSubscribed)),

              // Decorative Ethiopian pattern border
              _buildDecorativeBorder(),
            ],
          ),
        ),
      ),
    );
  }

  /// Unified layout: text left, image right (all screen sizes)
  Widget _buildLayout(BuildContext context, bool isSubscribed) {
    return Row(
      children: [
        // Left side: text (with padding)
        Expanded(
          flex: 3,
          child: Padding(
            padding: EdgeInsets.all(AppDesignSystem.spaceMD),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildTextContent(isSubscribed),
                if (!isSubscribed) ...[
                  SizedBox(height: AppDesignSystem.spaceLG),
                  const AuthActionButtons(),
                ],
              ],
            ),
          ),
        ),

        // Right side: image (full height, no padding, extends to right corner)
        Expanded(flex: 2, child: _buildImageSection(isSubscribed)),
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
            _product.category ??
                _product.brand ??
                'Authentic Ethiopian Product',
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
            widget.message ??
                'Discover the culture of Ethiopia, buy authentic goods',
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

  /// Image section spanning full height with gradient overlay (dim left -> bright right)
  Widget _buildImageSection(bool isSubscribed) {
    String? imageUrl;
    if (isSubscribed && _images.isNotEmpty) {
      imageUrl = _images.first;
    }

    return ClipRRect(
      // Only round the top-right and bottom-right corners
      borderRadius: BorderRadius.only(
        topRight: Radius.circular(AppDesignSystem.radiusLG),
        bottomRight: Radius.circular(AppDesignSystem.radiusLG),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Product image (full height and width)
          if (imageUrl != null)
            imageUrl.startsWith('assets/')
                ? Image.asset(imageUrl, fit: BoxFit.cover)
                : ErrorBoundaryImage(
                  imageUrl: normalizeImageUrlForDisplay(imageUrl),
                  fit: BoxFit.cover,
                )
          else
            Image.asset(
              'assets/images/onboarding_1.jpg',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return _buildFallbackImage();
              },
            ),

          // Gradient overlay: dim/transparent left -> bright right
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  AppDesignSystem.warmCream.withValues(alpha: 0.7), // Blend left
                  AppDesignSystem.warmCream.withValues(alpha: 0.3), // Medium
                  Colors.transparent, // Bright right (no overlay)
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
        ],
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
          height: 1,
          color: AppDesignSystem.warmGold.withValues(alpha: 0.3),
        ),
        Container(
          height: 12,
          padding: const EdgeInsets.symmetric(vertical: 2),
          color: Colors.white.withValues(alpha: 0.2),
          child: Row(
            children: List.generate(
              30,
              (index) => Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: index % 3 == 0
                        ? AppDesignSystem.warmGold
                        : index % 3 == 1
                            ? AppDesignSystem.warmBrown.withValues(alpha: 0.6)
                            : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        ),
        Container(
          height: 1,
          color: AppDesignSystem.warmGold.withValues(alpha: 0.3),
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

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: AppDesignSystem.spaceMD,
            vertical: AppDesignSystem.spaceSM,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.6),
            border: Border(
              top: BorderSide(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                width: 1.5,
              ),
            ),
          ),
          child: Row(
        children: [
          Icon(Icons.lock_outline, size: 20, color: AppDesignSystem.warmBrown),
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
              onPressed:
                  () => context.push(
                    isLoggedInPendingPayment
                        ? '/registration-fee'
                        : '/register',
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
      ),
    ),
  );
}
}
