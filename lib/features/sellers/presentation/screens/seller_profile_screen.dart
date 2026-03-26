import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import '../../../../core/design/app_design_system.dart';
import '../../../../shared/services/seller_service.dart';
import '../widgets/trust_indicators.dart';
import '../../../home/presentation/widgets/product_grid.dart';

/// Enhanced Seller Profile Screen with comprehensive trust indicators
class SellerProfileScreen extends ConsumerStatefulWidget {
  final String sellerId;

  const SellerProfileScreen({super.key, required this.sellerId});

  @override
  ConsumerState<SellerProfileScreen> createState() =>
      _SellerProfileScreenState();
}

class _SellerProfileScreenState extends ConsumerState<SellerProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final sellerAsync = ref.watch(sellerProfileProvider(widget.sellerId));

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      body: sellerAsync.when(
        loading: () => _buildLoadingState(context),
        error: (error, stack) => _buildErrorState(context, error),
        data: (seller) {
          if (seller == null) {
            return _buildNotFoundState(context);
          }
          return _buildSellerProfile(context, seller);
        },
      ),
    );
  }

  Widget _buildLoadingState(BuildContext context) {
    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: AppBar(
        backgroundColor: AppDesignSystem.background,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: AppDesignSystem.onBackground),
          onPressed: () => context.pop(),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              color: AppDesignSystem.primary,
              strokeWidth: 2,
            ),
            SizedBox(height: AppDesignSystem.spaceMD),
            Text(
              'Loading seller profile...',
              style: AppDesignSystem.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, Object error) {
    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: AppDesignSystem.onBackground),
          onPressed: () => context.pop(),
        ),
      ),
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(AppDesignSystem.space2XL),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(AppDesignSystem.spaceXL),
                decoration: BoxDecoration(
                  color: AppDesignSystem.errorContainer.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.error_outline_rounded,
                  size: 80,
                  color: AppDesignSystem.error,
                ),
              ),
              SizedBox(height: AppDesignSystem.spaceXL),
              Text(
                'Something went wrong',
                style: AppDesignSystem.headlineSmall.copyWith(
                  fontWeight: FontWeight.w900,
                  color: AppDesignSystem.onBackground,
                ),
              ),
              SizedBox(height: AppDesignSystem.spaceMD),
              Text(
                'We encountered an error while loading this profile. Please try again or explore other brands.',
                style: AppDesignSystem.bodyLarge.copyWith(
                  color: AppDesignSystem.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: AppDesignSystem.space2XL),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton(
                    onPressed: () => context.pop(),
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppDesignSystem.spaceXL,
                        vertical: AppDesignSystem.spaceMD,
                      ),
                      side: BorderSide(color: AppDesignSystem.outline),
                    ),
                    child: const Text('Go Back'),
                  ),
                  SizedBox(width: AppDesignSystem.spaceMD),
                  FilledButton(
                    onPressed: () => ref.invalidate(sellerProfileProvider(widget.sellerId)),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppDesignSystem.primary,
                      padding: EdgeInsets.symmetric(
                        horizontal: AppDesignSystem.spaceXL,
                        vertical: AppDesignSystem.spaceMD,
                      ),
                    ),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotFoundState(BuildContext context) {
    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: AppDesignSystem.onBackground),
          onPressed: () => context.pop(),
        ),
      ),
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(AppDesignSystem.space2XL),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(AppDesignSystem.spaceXL),
                decoration: BoxDecoration(
                  color: AppDesignSystem.surfaceVariant.withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.storefront_outlined,
                  size: 80,
                  color: AppDesignSystem.warmBrown.withValues(alpha: 0.5),
                ),
              ),
              SizedBox(height: AppDesignSystem.spaceXL),
              Text(
                'COLLECTION UNAVAILABLE',
                style: AppDesignSystem.headlineSmall.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2.5,
                  color: AppDesignSystem.warmBrown,
                ),
              ),
              SizedBox(height: AppDesignSystem.spaceMD),
              Text(
                'This exclusive boutique may have relocated or is temporarily offline. Continue your journey with our other curated artisans.',
                style: AppDesignSystem.bodyLarge.copyWith(
                  color: AppDesignSystem.onSurfaceVariant,
                  height: 1.6,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: AppDesignSystem.space2XL),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => context.pop(),
                  icon: const Icon(Icons.auto_awesome, size: 18),
                  label: const Text('DISCOVER OTHER BRANDS'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppDesignSystem.warmBrown,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
                    ),
                    textStyle: AppDesignSystem.labelLarge.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
              ),
              SizedBox(height: AppDesignSystem.spaceMD),
              TextButton(
                onPressed: () => context.go('/'),
                child: Text(
                  'RETURN TO MARKETPLACE',
                  style: AppDesignSystem.labelLarge.copyWith(
                    color: AppDesignSystem.warmGold,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSellerProfile(
    BuildContext context,
    SellerProfile sellerProfile,
  ) {
    final seller = sellerProfile.seller;
    return CustomScrollView(
      slivers: [
        // Enhanced app bar with seller image
        _buildSellerAppBar(context, seller),

        // Seller information
        SliverToBoxAdapter(
          child: Container(
            color: AppDesignSystem.background,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Business header
                _buildBusinessHeader(seller),

                SizedBox(height: AppDesignSystem.spaceMD),

                // Business information
                _buildBusinessInfo(seller),

                SizedBox(height: AppDesignSystem.spaceMD),

                // Contact information
                _buildContactInfo(context, seller),

                SizedBox(height: AppDesignSystem.spaceLG),

                // Seller's Products Section
                _buildProductsSection(context, sellerProfile),

                SizedBox(height: AppDesignSystem.spaceLG),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSellerAppBar(BuildContext context, SellerItem seller) {
    return SliverAppBar(
      expandedHeight: 300,
      pinned: true,
      backgroundColor: AppDesignSystem.background,
      leading: IconButton(
        icon: Container(
          padding: EdgeInsets.all(AppDesignSystem.spaceXS),
          decoration: BoxDecoration(
            color: AppDesignSystem.background.withValues(alpha: 0.9),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.arrow_back_ios,
            color: AppDesignSystem.onBackground,
            size: 18,
          ),
        ),
        onPressed: () => context.pop(),
      ),
      actions: [
        IconButton(
          icon: Container(
            padding: EdgeInsets.all(AppDesignSystem.spaceXS),
            decoration: BoxDecoration(
              color: AppDesignSystem.background.withValues(alpha: 0.9),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.share,
              color: AppDesignSystem.onBackground,
              size: 18,
            ),
          ),
          onPressed: () async {
            final link =
                '${Uri.parse('https://zemen.app').origin}/seller/${seller.id}';
            await SharePlus.instance.share(
              ShareParams(
                text: 'Check out ${seller.businessName} on Zemen: $link',
              ),
            );
          },
        ),
        SizedBox(width: AppDesignSystem.spaceSM),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            // Background image
            seller.businessImages.isNotEmpty
                ? CachedNetworkImage(
                  imageUrl: normalizeImageUrlForDisplay(
                    seller.businessImages.first,
                  ),
                  fit: BoxFit.cover,
                  placeholder:
                      (context, url) => Container(
                        color: AppDesignSystem.surfaceVariant,
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppDesignSystem.primary,
                            strokeWidth: 2,
                          ),
                        ),
                      ),
                  errorWidget:
                      (context, url, error) => Container(
                        color: AppDesignSystem.surfaceVariant,
                        child: Icon(
                          Icons.store_outlined,
                          size: AppDesignSystem.iconSizeLG * 3,
                          color: AppDesignSystem.onSurfaceVariant,
                        ),
                      ),
                )
                : Container(
                  color: AppDesignSystem.surfaceVariant,
                  child: Icon(
                    Icons.store_outlined,
                    size: AppDesignSystem.iconSizeLG * 3,
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                ),

            // Gradient overlay
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    AppDesignSystem.surface.withValues(alpha: 0.8),
                  ],
                ),
              ),
            ),

            // Verification badge overlay
            if (seller.isVerified)
              Positioned(
                bottom: 20,
                right: 20,
                child: Container(
                  padding: EdgeInsets.all(AppDesignSystem.spaceSM),
                  decoration: BoxDecoration(
                    color: AppDesignSystem.success,
                    borderRadius: BorderRadius.circular(AppDesignSystem.space2),
                    boxShadow: [
                      BoxShadow(
                        color: AppDesignSystem.shadow.withValues(alpha: 0.2),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified,
                        size: AppDesignSystem.iconSizeMD,
                        color: AppDesignSystem.onSuccess,
                      ),
                      SizedBox(width: AppDesignSystem.spaceXS),
                      Text(
                        'VERIFIED SELLER',
                        style: AppDesignSystem.labelMedium.copyWith(
                          color: AppDesignSystem.onSuccess,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBusinessHeader(SellerItem seller) {
    return Container(
      padding: EdgeInsets.all(AppDesignSystem.spaceLG),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDesignSystem.space4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Business name and rating
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      seller.businessName,
                      style: AppDesignSystem.headlineSmall.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: AppDesignSystem.spaceXS),
                    Row(
                      children: [
                        Icon(
                          Icons.star,
                          size: AppDesignSystem.iconSizeSM,
                          color: AppDesignSystem.warning,
                        ),
                        SizedBox(width: AppDesignSystem.spaceXS / 2),
                        Text(
                          '4.8',
                          style: AppDesignSystem.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(width: AppDesignSystem.spaceXS),
                        Text(
                          '(2,847 reviews)',
                          style: AppDesignSystem.bodySmall.copyWith(
                            color: AppDesignSystem.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Business logo
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppDesignSystem.surfaceVariant,
                  borderRadius: BorderRadius.circular(AppDesignSystem.space2),
                  border: Border.all(color: AppDesignSystem.outline, width: 1),
                ),
                child:
                    seller.businessImages.length > 1
                        ? ClipRRect(
                          borderRadius: BorderRadius.circular(
                            AppDesignSystem.space2,
                          ),
                          child: CachedNetworkImage(
                            imageUrl: normalizeImageUrlForDisplay(
                              seller.businessImages[1],
                            ),
                            fit: BoxFit.cover,
                            placeholder:
                                (context, url) => Icon(
                                  Icons.store,
                                  color: AppDesignSystem.onSurfaceVariant,
                                ),
                            errorWidget:
                                (context, url, error) => Icon(
                                  Icons.store,
                                  color: AppDesignSystem.onSurfaceVariant,
                                ),
                          ),
                        )
                        : Icon(
                          Icons.store,
                          color: AppDesignSystem.onSurfaceVariant,
                        ),
              ),
            ],
          ),

          SizedBox(height: AppDesignSystem.spaceMD),

          // Business description
          if (seller.businessDescription?.isNotEmpty == true) ...[
            Text(
              seller.businessDescription!,
              style: AppDesignSystem.bodyMedium.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: AppDesignSystem.spaceMD),
          ],

          // Trust indicators with action icons on the right
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TrustIndicators(
                  isVerified: seller.isVerified,
                  rating: seller.rating,
                  reviewCount: seller.totalSales,
                  completedOrders: seller.totalSales,
                  hasReturnPolicy: true,
                  hasSecurePayment: true,
                  yearsInBusiness:
                      seller.establishedYear != null
                          ? DateTime.now().year - seller.establishedYear!
                          : 0,
                  showDetailed: false,
                ),
              ),
              SizedBox(width: AppDesignSystem.spaceSM),
              // Action icons row
              Row(
                children: [
                  IconButton(
                    onPressed: () => _messageSeller(context, seller.id),
                    icon: Icon(Icons.chat_bubble_outline),
                    style: IconButton.styleFrom(
                      backgroundColor: AppDesignSystem.primary,
                      foregroundColor: AppDesignSystem.onPrimary,
                    ),
                    tooltip: 'Chat',
                  ),
                  SizedBox(width: AppDesignSystem.spaceXS),
                  IconButton(
                    onPressed: () => _followSeller(context, seller.id),
                    icon: Icon(Icons.favorite_border),
                    style: IconButton.styleFrom(
                      backgroundColor: AppDesignSystem.surfaceVariant,
                      foregroundColor: AppDesignSystem.primary,
                    ),
                    tooltip: 'Follow',
                  ),
                  SizedBox(width: AppDesignSystem.spaceXS),
                  IconButton(
                    onPressed: () => _reportSeller(context, seller.id),
                    icon: Icon(Icons.report_outlined),
                    style: IconButton.styleFrom(
                      backgroundColor: AppDesignSystem.surfaceVariant,
                      foregroundColor: AppDesignSystem.error,
                    ),
                    tooltip: 'Report',
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBusinessInfo(SellerItem seller) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceLG),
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
            'Business Information',
            style: AppDesignSystem.titleMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: AppDesignSystem.spaceMD),

          _buildInfoRow(
            icon: Icons.business,
            title: 'Business Type',
            value: seller.businessType,
          ),

          _buildInfoRow(
            icon: Icons.location_on,
            title: 'Location',
            value: _getFullAddress(seller),
          ),

          if (seller.establishedYear != null)
            _buildInfoRow(
              icon: Icons.calendar_today,
              title: 'Established',
              value: seller.establishedYear.toString(),
            ),

          if (seller.specialties.isNotEmpty)
            _buildInfoRow(
              icon: Icons.star,
              title: 'Specialties',
              value: seller.specialties.join(', '),
            ),
        ],
      ),
    );
  }

  Widget _buildContactInfo(BuildContext context, SellerItem seller) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceLG),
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
            'Contact Information',
            style: AppDesignSystem.titleMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: AppDesignSystem.spaceMD),

          _buildContactRow(
            icon: Icons.email,
            title: 'Email',
            value: seller.email,
            onTap: () => _messageSeller(context, seller.id),
          ),

          _buildContactRow(
            icon: Icons.phone,
            title: 'Phone',
            value: seller.businessAddress['phone'] ?? seller.phone,
            onTap:
                () =>
                    _callPhone(seller.businessAddress['phone'] ?? seller.phone),
          ),

          // Social media links
          if (seller.socialMedia.isNotEmpty) ...[
            SizedBox(height: AppDesignSystem.spaceSM),
            Divider(color: AppDesignSystem.outline),
            SizedBox(height: AppDesignSystem.spaceSM),
            Text(
              'Social Media',
              style: AppDesignSystem.labelMedium.copyWith(
                fontWeight: FontWeight.bold,
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
            SizedBox(height: AppDesignSystem.spaceSM),
            if (seller.socialMedia['instagram'] != null)
              _buildContactRow(
                icon: Icons.camera_alt,
                title: 'Instagram',
                value: seller.socialMedia['instagram']!,
                onTap:
                    () => _openSocialMedia(
                      'instagram',
                      seller.socialMedia['instagram']!,
                    ),
              ),
            if (seller.socialMedia['facebook'] != null)
              _buildContactRow(
                icon: Icons.facebook,
                title: 'Facebook',
                value: seller.socialMedia['facebook']!,
                onTap:
                    () => _openSocialMedia(
                      'facebook',
                      seller.socialMedia['facebook']!,
                    ),
              ),
            if (seller.socialMedia['telegram'] != null)
              _buildContactRow(
                icon: Icons.telegram,
                title: 'Telegram',
                value: seller.socialMedia['telegram']!,
                onTap:
                    () => _openSocialMedia(
                      'telegram',
                      seller.socialMedia['telegram']!,
                    ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildProductsSection(
    BuildContext context,
    SellerProfile sellerProfile,
  ) {
    final seller = sellerProfile.seller;
    final products = sellerProfile.products;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceLG),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'PRODUCTS FROM ${seller.businessName.toUpperCase()}',
                style: AppDesignSystem.titleMedium.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                ),
              ),
              Text(
                '${products.length} items',
                style: AppDesignSystem.bodyMedium.copyWith(
                  color: AppDesignSystem.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          SizedBox(height: AppDesignSystem.spaceMD),

          if (products.isEmpty)
            Container(
              padding: EdgeInsets.all(AppDesignSystem.spaceLG),
              decoration: BoxDecoration(
                color: AppDesignSystem.surfaceVariant,
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
              ),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 48,
                      color: AppDesignSystem.onSurfaceVariant,
                    ),
                    SizedBox(height: AppDesignSystem.spaceSM),
                    Text(
                      'No products yet',
                      style: AppDesignSystem.bodyMedium.copyWith(
                        color: AppDesignSystem.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ProductGrid(
              products: products,
              isLoading: false,
              createCartItemCallback: ProductGrid.createDefaultCartItem,
              heroTagPrefix: 'seller_${seller.id}',
            ),
        ],
      ),
    );
  }

  // Helpers

  String _getFullAddress(SellerItem seller) {
    final address = seller.businessAddress;
    final parts = <String>[];

    if (address['street']?.isNotEmpty == true) parts.add(address['street']!);
    if (address['city']?.isNotEmpty == true) parts.add(address['city']!);
    if (address['region']?.isNotEmpty == true) parts.add(address['region']!);

    return parts.isNotEmpty ? parts.join(', ') : seller.businessLocation;
  }

  Future<void> _callPhone(String phone) async {
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _openSocialMedia(String platform, String handle) async {
    String url;

    // Remove @ if present
    final cleanHandle = handle.startsWith('@') ? handle.substring(1) : handle;

    switch (platform.toLowerCase()) {
      case 'instagram':
        url = 'https://instagram.com/$cleanHandle';
        break;
      case 'facebook':
        url = 'https://facebook.com/$cleanHandle';
        break;
      case 'telegram':
        url = 'https://t.me/$cleanHandle';
        break;
      default:
        return;
    }

    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _followSeller(BuildContext context, String sellerId) async {
    final messenger = ScaffoldMessenger.of(context);
    final followersCount = await SellerService.followSeller(sellerId);
    if (followersCount != null) {
      // Invalidate the seller profile so it refreshes with new follower counts
      ref.invalidate(sellerProfileProvider(sellerId));
      messenger.showSnackBar(
        SnackBar(content: Text('Following seller • $followersCount followers')),
      );
    } else {
      messenger.showSnackBar(SnackBar(content: Text('Failed to follow')));
    }
  }

  Future<void> _reportSeller(BuildContext context, String sellerId) async {
    final controller = TextEditingController();
    final res = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text('Report Seller'),
            content: TextField(
              controller: controller,
              maxLines: 3,
              decoration: InputDecoration(hintText: 'Reason'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text('Report'),
              ),
            ],
          ),
    );
    if (res == true && controller.text.trim().isNotEmpty) {
      final reportsCount = await SellerService.reportSeller(
        sellerId,
        controller.text.trim(),
      );
      if (!mounted || !context.mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      if (reportsCount != null) {
        // Refresh UI
        ref.invalidate(sellerProfileProvider(sellerId));
        messenger.showSnackBar(
          SnackBar(content: Text('Reported • $reportsCount reports')),
        );
      } else {
        messenger.showSnackBar(SnackBar(content: Text('Failed to report')));
      }
    }
  }

  // Show an in-app dialog to message the seller using server-side contact endpoint
  Future<void> _messageSeller(BuildContext context, String sellerId) async {
    final subjectController = TextEditingController();
    final bodyController = TextEditingController();

    final res = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text('Message Seller'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: subjectController,
                  decoration: InputDecoration(hintText: 'Subject'),
                ),
                SizedBox(height: AppDesignSystem.spaceSM),
                TextField(
                  controller: bodyController,
                  maxLines: 4,
                  decoration: InputDecoration(hintText: 'Message'),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text('Send'),
              ),
            ],
          ),
    );

    if (res == true && bodyController.text.trim().isNotEmpty) {
      final ok = await SellerService.contactSeller(
        sellerId,
        subject: subjectController.text.trim(),
        message: bodyController.text.trim(),
      );
      if (!mounted || !context.mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      messenger.showSnackBar(
        SnackBar(content: Text(ok ? 'Message sent' : 'Failed to send message')),
      );
    }
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: AppDesignSystem.spaceXS),
      child: Row(
        children: [
          Icon(
            icon,
            size: AppDesignSystem.iconSizeMD,
            color: AppDesignSystem.onSurfaceVariant,
          ),
          SizedBox(width: AppDesignSystem.spaceMD),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                ),
                Text(
                  value,
                  style: AppDesignSystem.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactRow({
    required IconData icon,
    required String title,
    required String value,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDesignSystem.space2),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: AppDesignSystem.spaceXS),
        child: Row(
          children: [
            Icon(
              icon,
              size: AppDesignSystem.iconSizeMD,
              color: AppDesignSystem.primary,
            ),
            SizedBox(width: AppDesignSystem.spaceMD),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppDesignSystem.bodySmall.copyWith(
                      color: AppDesignSystem.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    value,
                    style: AppDesignSystem.bodyMedium.copyWith(
                      color: AppDesignSystem.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (onTap != null)
              Icon(
                Icons.chevron_right,
                color: AppDesignSystem.onSurfaceVariant,
              ),
          ],
        ),
      ),
    );
  }
}

/// Provider for seller profile - reusing from original file
final sellerProfileProvider = FutureProvider.family<SellerProfile?, String>((
  ref,
  sellerId,
) async {
  return await SellerService.getSellerProfile(sellerId);
});
