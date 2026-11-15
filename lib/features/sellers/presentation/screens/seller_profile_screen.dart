import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:zemen/shared/utils/share_helper.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/shared/widgets/login_promotional_sheet.dart';
import '../../../../core/design/app_design_system.dart';
import '../../../../shared/services/seller_service.dart';
import '../widgets/trust_indicators.dart';
import '../../../home/presentation/widgets/product_grid.dart';
import 'package:zemen/features/moderation/data/models/report_model.dart';
import 'package:zemen/features/moderation/presentation/widgets/report_content_dialog.dart';
import 'package:zemen/features/moderation/presentation/widgets/block_user_dialog.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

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
      body: Stack(
        children: [
          // Background Pattern Layer
          Positioned.fill(
            child: Image.asset(
              'assets/images/ethiopian_pattern_bg.jpg',
              fit: BoxFit.cover,
            ),
          ),

          // Gradient Veil
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppDesignSystem.warmCream.withValues(alpha: 0.85),
                    AppDesignSystem.warmCream.withValues(alpha: 0.95),
                  ],
                ),
              ),
            ),
          ),

          sellerAsync.when(
            loading: () => _buildLoadingState(context),
            error: (error, stack) => _buildErrorState(context, error),
            data: (seller) {
              if (seller == null) {
                return _buildNotFoundState(context);
              }
              return _buildSellerProfile(context, seller);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(
            color: AppDesignSystem.warmGold,
            strokeWidth: 3,
          ),
          const SizedBox(height: 16),
          Text(
            'Discovering Artisan Details...',
            style: AppDesignSystem.bodyMedium.copyWith(
              color: AppDesignSystem.warmBrown,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, Object error) {
    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: AppDesignSystem.onBackground),
          onPressed: () => context.pop(),
        ),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/ethiopian_pattern_bg.jpg',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: Container(color: Colors.white.withValues(alpha: 0.9)),
          ),
          Center(
            child: Padding(
              padding: EdgeInsets.all(AppDesignSystem.space2XL),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: EdgeInsets.all(AppDesignSystem.spaceXL),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.errorContainer.withValues(
                        alpha: 0.1,
                      ),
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
                        onPressed:
                            () => ref.invalidate(
                              sellerProfileProvider(widget.sellerId),
                            ),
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
        ],
      ),
    );
  }

  Widget _buildNotFoundState(BuildContext context) {
    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: AppDesignSystem.onBackground),
          onPressed: () => context.pop(),
        ),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/ethiopian_pattern_bg.jpg',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: Container(color: Colors.white.withValues(alpha: 0.9)),
          ),
          Center(
            child: Padding(
              padding: EdgeInsets.all(AppDesignSystem.space2XL),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: EdgeInsets.all(AppDesignSystem.spaceXL),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.surfaceVariant.withValues(
                        alpha: 0.3,
                      ),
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
                          borderRadius: BorderRadius.circular(
                            AppDesignSystem.radiusLG,
                          ),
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
        ],
      ),
    );
  }

  Widget _buildSellerProfile(
    BuildContext context,
    SellerProfile sellerProfile,
  ) {
    final seller = sellerProfile.seller;
    final isDesktop = WebLayout.isDesktopWeb(context);

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        _buildSellerAppBar(context, seller),

        SliverToBoxAdapter(
          child: isDesktop
              ? WebLayout.constrain(
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildBusinessHeader(seller),
                        const SizedBox(height: 24),
                        _buildBusinessInfo(seller),
                        const SizedBox(height: 24),
                        _buildContactInfo(context, seller),
                        const SizedBox(height: 32),
                        _buildProductsSection(context, sellerProfile),
                        const SizedBox(height: 48),
                      ],
                    ),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 16),
                      _buildBusinessHeader(seller),
                      const SizedBox(height: 16),
                      _buildBusinessInfo(seller),
                      const SizedBox(height: 16),
                      _buildContactInfo(context, seller),
                      const SizedBox(height: 24),
                      _buildProductsSection(context, sellerProfile),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
        ),

        if (isDesktop)
          const SliverToBoxAdapter(
            child: WebFooter(),
          ),
      ],
    );
  }

  Widget _buildSellerAppBar(BuildContext context, SellerItem seller) {
    return SliverAppBar(
      expandedHeight: 320,
      pinned: true,
      stretch: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: IconButton(
        icon: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: const EdgeInsets.all(8),
              color: Colors.white.withValues(alpha: 0.3),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: AppDesignSystem.warmBrown,
                size: 18,
              ),
            ),
          ),
        ),
        onPressed: () => context.pop(),
      ),
      actions: [
        IconButton(
          icon: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                padding: const EdgeInsets.all(8),
                color: Colors.white.withValues(alpha: 0.3),
                child: const Icon(
                  Icons.share_rounded,
                  color: AppDesignSystem.warmBrown,
                  size: 18,
                ),
              ),
            ),
          ),
          onPressed: () async {
            final link =
                '${Uri.parse('https://zemen.app').origin}/seller/${seller.id}';
            await ShareHelper.shareText(
              context: context,
              text: 'Explore ${seller.businessName} on MUDAY Heritage: $link',
              subject: seller.businessName,
              title: 'Share ${seller.businessName}',
              copiedMessage: 'Seller link copied to clipboard!',
              failureMessage:
                  'Unable to share seller profile right now. Please try again.',
            );
          },
        ),
        PopupMenuButton<String>(
          icon: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                padding: const EdgeInsets.all(8),
                color: Colors.white.withValues(alpha: 0.3),
                child: const Icon(
                  Icons.more_vert_rounded,
                  color: AppDesignSystem.warmBrown,
                  size: 18,
                ),
              ),
            ),
          ),
          tooltip: 'More options',
          onSelected: (value) async {
            if (value == 'report') {
              await showReportContentDialog(
                context,
                targetId: seller.id,
                contentType: ReportContentType.seller,
                contentTitle: seller.businessName,
              );
            } else if (value == 'block') {
              final blocked = await showBlockUserDialog(
                context,
                userId: seller.id,
                userName: seller.businessName,
              );
              if (blocked == true && context.mounted) {
                context.pop();
              }
            }
          },
          itemBuilder:
              (context) => [
                const PopupMenuItem(
                  value: 'report',
                  child: Row(
                    children: [
                      Icon(Icons.flag_outlined, color: Colors.orange, size: 20),
                      SizedBox(width: 8),
                      Text('Report Seller'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'block',
                  child: Row(
                    children: [
                      Icon(Icons.block_outlined, color: Colors.red, size: 20),
                      SizedBox(width: 8),
                      Text('Block Seller'),
                    ],
                  ),
                ),
              ],
        ),
        const SizedBox(width: 16),
      ],
      flexibleSpace: FlexibleSpaceBar(
        stretchModes: const [
          StretchMode.zoomBackground,
          StretchMode.blurBackground,
        ],
        background: Stack(
          fit: StackFit.expand,
          children: [
            seller.businessImages.isNotEmpty
                ? CachedNetworkImage(
                  imageUrl: normalizeImageUrlForDisplay(
                    seller.businessImages.first,
                  ),
                  fit: BoxFit.cover,
                )
                : Container(
                  color: AppDesignSystem.warmCream,
                  child: const Icon(
                    Icons.store_rounded,
                    size: 80,
                    color: AppDesignSystem.warmGold,
                  ),
                ),

            // Gradient Overlays
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.3),
                    Colors.transparent,
                    AppDesignSystem.warmCream.withValues(alpha: 0.8),
                  ],
                ),
              ),
            ),

            if (seller.isVerified)
              Positioned(
                bottom: 24,
                right: 24,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.3),
                        border: Border.all(
                          color: const Color(0xFF1DA1F2).withValues(alpha: 0.4),
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const SellerVerificationBadge(),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBusinessHeader(SellerItem seller) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              seller.businessName,
                              style: AppDesignSystem.headlineSmall.copyWith(
                                fontWeight: FontWeight.w900,
                                color: AppDesignSystem.warmBrown,
                              ),
                            ),
                            if (seller.isVerified) ...[
                              const Icon(
                                Icons.verified,
                                color: Color(0xFF1DA1F2),
                                size: 18,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              size: 16,
                              color: AppDesignSystem.warmGold,
                            ),
                            Text(
                              '4.8',
                              style: AppDesignSystem.bodyMedium.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppDesignSystem.warmBrown,
                              ),
                            ),
                            Text(
                              '(Elite Collection)',
                              style: AppDesignSystem.bodySmall.copyWith(
                                color: AppDesignSystem.warmGold,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (seller.registrationType == 'self-registered' &&
                                seller.approvalStatus != 'approved')
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      seller.approvalStatus == 'pending'
                                          ? AppDesignSystem.warmGold.withValues(
                                            alpha: 0.15,
                                          )
                                          : Colors.red.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      seller.approvalStatus == 'pending'
                                          ? Icons.schedule_rounded
                                          : Icons.cancel_rounded,
                                      size: 12,
                                      color:
                                          seller.approvalStatus == 'pending'
                                              ? AppDesignSystem.warmGold
                                              : Colors.red,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      seller.approvalStatus == 'pending'
                                          ? 'Pending Verification'
                                          : 'Verification Rejected',
                                      style: AppDesignSystem.labelSmall
                                          .copyWith(
                                            color:
                                                seller.approvalStatus ==
                                                        'pending'
                                                    ? AppDesignSystem.warmGold
                                                    : Colors.red,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _buildBusinessLogo(seller),
                ],
              ),

              if (seller.businessDescription?.isNotEmpty == true) ...[
                const SizedBox(height: 16),
                Text(
                  seller.businessDescription!,
                  style: AppDesignSystem.bodyMedium.copyWith(
                    color: AppDesignSystem.warmBrown.withValues(alpha: 0.7),
                    height: 1.5,
                  ),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                ),
              ],

              const SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: TrustIndicators(
                      isVerified: false,
                      rating: seller.rating,
                      reviewCount: seller.totalSales,
                      completedOrders: seller.totalSales,
                      yearsInBusiness:
                          DateTime.now().year - seller.establishedYear,
                      showDetailed: false,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildActionButtons(context, seller),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBusinessLogo(SellerItem seller) {
    // Try to get an image from:
    final displayImageUrl = seller.primaryImageUrl;

    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
            blurRadius: 10,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child:
            displayImageUrl != null
                ? CachedNetworkImage(
                  imageUrl: displayImageUrl,
                  fit: BoxFit.cover,
                  placeholder:
                      (context, url) => const Icon(
                        Icons.storefront_rounded,
                        color: AppDesignSystem.warmGold,
                      ),
                  errorWidget:
                      (context, url, error) => const Icon(
                        Icons.storefront_rounded,
                        color: AppDesignSystem.warmGold,
                      ),
                )
                : const Icon(
                  Icons.storefront_rounded,
                  color: AppDesignSystem.warmGold,
                ),
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, SellerItem seller) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _CircleActionButton(
          icon: Icons.chat_bubble_outline_rounded,
          color: AppDesignSystem.warmGold,
          onTap: () => _openSellerChat(context, seller),
        ),
        const SizedBox(width: 8),
        _CircleActionButton(
          icon: Icons.favorite_border_rounded,
          color: AppDesignSystem.warmBrown,
          onTap: () => _followSeller(context, seller.id),
        ),
      ],
    );
  }

  Widget _buildBusinessInfo(SellerItem seller) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Artisan Profile',
                style: AppDesignSystem.titleSmall.copyWith(
                  fontWeight: FontWeight.w900,
                  color: AppDesignSystem.warmBrown,
                ),
              ),
              const SizedBox(height: 16),
              _buildInfoRow(
                icon: Icons.category_rounded,
                title: 'Specialization',
                value: seller.businessType,
              ),
              _buildInfoRow(
                icon: Icons.location_on_rounded,
                title: 'Base of Operations',
                value: _getFullAddress(seller),
              ),
              _buildInfoRow(
                icon: Icons.history_edu_rounded,
                title: 'Legacy Since',
                value: seller.establishedYear.toString(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContactInfo(BuildContext context, SellerItem seller) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Direct Connection',
                style: AppDesignSystem.titleSmall.copyWith(
                  fontWeight: FontWeight.w900,
                  color: AppDesignSystem.warmBrown,
                ),
              ),
              const SizedBox(height: 16),
              _buildContactRow(
                icon: Icons.alternate_email_rounded,
                title: 'Official Mail',
                value: seller.email,
                onTap: () => _messageSeller(context, seller.email),
              ),
              _buildContactRow(
                icon: Icons.phone_android_rounded,
                title: 'Concierge Line',
                value: seller.businessAddress['phone'] ?? seller.phone,
                onTap:
                    () => _callPhone(
                      seller.businessAddress['phone'] ?? seller.phone,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProductsSection(
    BuildContext context,
    SellerProfile sellerProfile,
  ) {
    final seller = sellerProfile.seller;
    final products = sellerProfile.products;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'BOUTIQUE COLLECTION',
              style: AppDesignSystem.labelLarge.copyWith(
                fontWeight: FontWeight.w900,
                color: AppDesignSystem.warmBrown,
                letterSpacing: 1,
              ),
            ),
            Text(
              '${products.length} Designs',
              style: AppDesignSystem.labelMedium.copyWith(
                color: AppDesignSystem.warmGold,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (products.isEmpty)
          Center(
            child: Text(
              'Artisan preparing new creations...',
              style: AppDesignSystem.bodySmall,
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

  void _openSellerChat(BuildContext context, SellerItem seller) {
    final authState = ref.read(authServiceProvider);
    if (!authState.isAuthenticated) {
      LoginPromotionalSheet.show(context);
      return;
    }

    context.push(
      '/seller/${seller.id}/chat',
      extra: {
        'sellerId': seller.id,
        'buyerId': authState.user?.id,
        'sellerName': seller.businessName,
      },
    );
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

  Future<void> _messageSeller(BuildContext context, String email) async {
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Seller email is unavailable')),
      );
      return;
    }

    final uri = Uri(
      scheme: 'mailto',
      path: cleanEmail,
      queryParameters: {'subject': 'Message from MUDAY'},
    );
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the email app')),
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

class _CircleActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _CircleActionButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Icon(icon, color: color, size: 20),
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
