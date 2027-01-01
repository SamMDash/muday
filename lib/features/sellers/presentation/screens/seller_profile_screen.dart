import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/database/local_entity_providers.dart';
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
  String _productSearch = '';
  String _selectedProductCategory = '';
  String _productSort = 'newest';
  @override
  Widget build(BuildContext context) {
    final sellerAsync = ref.watch(sellerProfileProvider(widget.sellerId));

    return Scaffold(
      body: Stack(
        children: [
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
          CircularProgressIndicator(
            color: AppDesignSystem.warmGold,
            strokeWidth: 3,
          ),
          const SizedBox(height: 16),
          Text(
            'Discovering Artisan Details...',
            style: AppDesignSystem.bodyMedium.copyWith(
              color: AppDesignSystem.heading,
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
            child: const SizedBox.shrink(),
          ),
          Positioned.fill(
            child: Container(color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.94)),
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
            child: const SizedBox.shrink(),
          ),
          Positioned.fill(
            child: Container(color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.94)),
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
                      color: AppDesignSystem.heading.withValues(alpha: 0.5),
                    ),
                  ),
                  SizedBox(height: AppDesignSystem.spaceXL),
                  Text(
                    'COLLECTION UNAVAILABLE',
                    style: AppDesignSystem.headlineSmall.copyWith(
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.5,
                      color: AppDesignSystem.heading,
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
                        backgroundColor: AppDesignSystem.heading,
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
                    padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.getResponsivePadding(context).left, vertical: 20),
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
                  padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.getResponsivePadding(context).left),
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
              color: Theme.of(context).colorScheme.surface,
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: AppDesignSystem.heading,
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
                child: Icon(
                  Icons.share_rounded,
                  color: AppDesignSystem.heading,
                  size: 18,
                ),
              ),
            ),
          ),
          onPressed: () async {
            final link =
                'https://app.mudayshop.com/sellers/${seller.id}';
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
        if (ref.watch(authServiceProvider).user?.id != seller.id)
          PopupMenuButton<String>(
          icon: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                padding: const EdgeInsets.all(8),
                color: Colors.white.withValues(alpha: 0.3),
                child: Icon(
                  Icons.more_vert_rounded,
                  color: AppDesignSystem.heading,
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
                PopupMenuItem(
                  value: 'report',
                  child: Row(
                    children: [
                      Icon(Icons.flag_outlined, color: AppDesignSystem.warning, size: 20),
                      SizedBox(width: 8),
                      Text('Report Seller'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'block',
                  child: Row(
                    children: [
                      Icon(Icons.block_outlined, color: AppDesignSystem.error, size: 20),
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
                  child: Icon(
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
                                color: AppDesignSystem.heading,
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
                            if (seller.rating > 0) ...[
                              Icon(Icons.star_rounded, size: 16, color: AppDesignSystem.warmGold),
                              Text(seller.rating.toStringAsFixed(1), style: AppDesignSystem.bodyMedium.copyWith(fontWeight: FontWeight.w800, color: AppDesignSystem.heading)),
                            ],
                            if (seller.totalSales > 0)
                              Text('${seller.totalSales} sales', style: AppDesignSystem.bodySmall.copyWith(color: AppDesignSystem.onSurfaceVariant)),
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
                                          : AppDesignSystem.errorContainer,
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
                                              : AppDesignSystem.error,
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
                                                    : AppDesignSystem.error,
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
                    color: AppDesignSystem.heading.withValues(alpha: 0.7),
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
                      isVerified: seller.isVerified,
                      rating: seller.rating,
                      reviewCount: 0,
                      completedOrders: seller.totalSales,
                      yearsInBusiness: seller.establishedYear > 0 ? DateTime.now().year - seller.establishedYear : 0,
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
                      (context, url) => Icon(
                        Icons.storefront_rounded,
                        color: AppDesignSystem.warmGold,
                      ),
                  errorWidget:
                      (context, url, error) => Icon(
                        Icons.storefront_rounded,
                        color: AppDesignSystem.warmGold,
                      ),
                )
                : Icon(
                  Icons.storefront_rounded,
                  color: AppDesignSystem.warmGold,
                ),
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, SellerItem seller) {
    return _CircleActionButton(
      icon: Icons.chat_bubble_outline_rounded,
      color: AppDesignSystem.warmGold,
      onTap: () => _openSellerChat(context, seller),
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
                  color: AppDesignSystem.heading,
                ),
              ),
              const SizedBox(height: 16),
              _buildInfoRow(
                icon: Icons.category_rounded,
                title: 'Specialization',
                value: seller.businessCategory.isNotEmpty ? seller.businessCategory : seller.businessType,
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
    // Only expose a phone number explicitly published in business contact
    // details. Never fall back to the account-level profile phone.
    final businessPhone = (seller.businessAddress['phone'] ?? '').trim();
    if (businessPhone.isEmpty) return const SizedBox.shrink();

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
                'Contact the shop',
                style: AppDesignSystem.titleSmall.copyWith(
                  fontWeight: FontWeight.w900,
                  color: AppDesignSystem.heading,
                ),
              ),
              const SizedBox(height: 16),
              _buildContactRow(
                icon: Icons.phone_android_rounded,
                title: 'Business phone',
                value: businessPhone,
                onTap: () => _callPhone(businessPhone),
              ),
              const SizedBox(height: 12),
              _buildContactRow(
                icon: Icons.chat_outlined,
                title: 'WhatsApp',
                value: 'Message the shop on WhatsApp',
                onTap: () => _openWhatsApp(businessPhone),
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
    final allProducts = sellerProfile.products;
    final categories = allProducts
        .map((product) => product.category.trim())
        .where((category) => category.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    final query = _productSearch.trim().toLowerCase();
    final filteredProducts = allProducts.where((product) {
      final matchesQuery = query.isEmpty ||
          [
            product.name,
            product.category,
            product.brand,
            ...product.tags,
          ].any((value) => value.toLowerCase().contains(query));
      final matchesCategory = _selectedProductCategory.isEmpty ||
          product.category == _selectedProductCategory;
      return matchesQuery && matchesCategory;
    }).toList()
      ..sort((a, b) {
        switch (_productSort) {
          case 'price-low':
            return a.finalPrice.compareTo(b.finalPrice);
          case 'price-high':
            return b.finalPrice.compareTo(a.finalPrice);
          case 'rating':
            return b.rating.compareTo(a.rating);
          case 'name':
            return a.name.toLowerCase().compareTo(b.name.toLowerCase());
          default:
            return (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
                .compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0));
        }
      });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'SHOP THE COLLECTION',
              style: AppDesignSystem.labelLarge.copyWith(
                fontWeight: FontWeight.w900,
                color: AppDesignSystem.heading,
                letterSpacing: 1,
              ),
            ),
            Text(
              '${filteredProducts.length} of ${allProducts.length} pieces',
              style: AppDesignSystem.labelMedium.copyWith(
                color: AppDesignSystem.warmGold,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        TextField(
          onChanged: (value) => setState(() => _productSearch = value),
          decoration: InputDecoration(
            hintText: 'Search this shop by product, craft or brand',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _productSearch.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    onPressed: () => setState(() => _productSearch = ''),
                    icon: const Icon(Icons.close_rounded),
                  ),
            filled: true,
            fillColor: Theme.of(context).colorScheme.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            SizedBox(
              width: 190,
              child: DropdownButtonFormField<String>(
                value: _selectedProductCategory.isEmpty ? '' : _selectedProductCategory,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Craft category',
                  isDense: true,
                  filled: true,
                  fillColor: Theme.of(context).colorScheme.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: [
                  const DropdownMenuItem(value: '', child: Text('All categories')),
                  ...categories.map((category) => DropdownMenuItem(
                    value: category,
                    child: Text(category, overflow: TextOverflow.ellipsis),
                  )),
                ],
                onChanged: (value) => setState(() => _selectedProductCategory = value ?? ''),
              ),
            ),
            SizedBox(
              width: 170,
              child: DropdownButtonFormField<String>(
                value: _productSort,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Sort by',
                  isDense: true,
                  filled: true,
                  fillColor: Theme.of(context).colorScheme.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: const [
                  DropdownMenuItem(value: 'newest', child: Text('Newest')),
                  DropdownMenuItem(value: 'rating', child: Text('Top rated')),
                  DropdownMenuItem(value: 'price-low', child: Text('Price: low to high')),
                  DropdownMenuItem(value: 'price-high', child: Text('Price: high to low')),
                  DropdownMenuItem(value: 'name', child: Text('Name: A–Z')),
                ],
                onChanged: (value) => setState(() => _productSort = value ?? 'newest'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (allProducts.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
            ),
            child: Column(
              children: [
                Icon(Icons.storefront_outlined, size: 34, color: Theme.of(context).colorScheme.onSurfaceVariant),
                const SizedBox(height: 10),
                Text('This shop is preparing its collection', style: AppDesignSystem.titleMedium),
                const SizedBox(height: 4),
                Text('New approved products will appear here when they are available.', textAlign: TextAlign.center, style: AppDesignSystem.bodySmall),
              ],
            ),
          )
        else if (filteredProducts.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
            ),
            child: Column(
              children: [
                const Icon(Icons.search_off_rounded, size: 32),
                const SizedBox(height: 8),
                Text('No pieces match these filters', style: AppDesignSystem.titleMedium),
                Text('Try another search or category.', style: AppDesignSystem.bodySmall),
                TextButton(
                  onPressed: () => setState(() {
                    _productSearch = '';
                    _selectedProductCategory = '';
                    _productSort = 'newest';
                  }),
                  child: const Text('Clear filters'),
                ),
              ],
            ),
          )
        else
          ProductGrid(
            products: filteredProducts,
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

  String _normalizeBusinessPhone(String phone) {
    final trimmed = phone.trim();
    final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('00')) return digits.substring(2);
    if (digits.startsWith('251')) return digits;
    if (digits.startsWith('0') && digits.length == 10) {
      return '251${digits.substring(1)}';
    }
    if (digits.startsWith('9') && digits.length == 9) {
      return '251$digits';
    }
    return digits;
  }

  Future<void> _callPhone(String phone) async {
    final normalized = _normalizeBusinessPhone(phone);
    if (normalized.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: '+$normalized');
    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the phone app')),
      );
    }
  }

  Future<void> _openWhatsApp(String phone) async {
    final normalized = _normalizeBusinessPhone(phone);
    if (normalized.isEmpty) return;
    final uri = Uri.parse('https://wa.me/$normalized');
    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open WhatsApp')),
      );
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
final sellerProfileProvider = StreamProvider.family<SellerProfile?, String>((
  ref,
  sellerId,
) async* {
  final store = ref.watch(localEntityStoreProvider);
  var cached = await store.getById('seller_profile', sellerId);
  if (cached != null) yield SellerProfile.fromJson(cached.payload);

  // Cold-cache users see the normal loading state until the first fetch ends;
  // returning users see the local profile immediately while it reconciles.
  await SellerService.getSellerProfile(sellerId);
  cached = await store.getById('seller_profile', sellerId);
  yield cached == null ? null : SellerProfile.fromJson(cached.payload);

  yield* store.watch('seller_profile').map((records) {
    for (final record in records) {
      if (record.entityId == sellerId) {
        return SellerProfile.fromJson(record.payload);
      }
    }
    return null;
  });
});
