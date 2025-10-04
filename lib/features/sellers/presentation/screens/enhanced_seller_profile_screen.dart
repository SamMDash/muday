import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/design/app_design_system.dart';
import '../../../../shared/services/seller_service.dart';
import '../widgets/trust_indicators.dart';

/// Enhanced Seller Profile Screen with comprehensive trust indicators
class EnhancedSellerProfileScreen extends ConsumerStatefulWidget {
  final String sellerId;

  const EnhancedSellerProfileScreen({super.key, required this.sellerId});

  @override
  ConsumerState<EnhancedSellerProfileScreen> createState() =>
      _EnhancedSellerProfileScreenState();
}

class _EnhancedSellerProfileScreenState
    extends ConsumerState<EnhancedSellerProfileScreen> {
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
        backgroundColor: AppDesignSystem.background,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: AppDesignSystem.onBackground),
          onPressed: () => context.pop(),
        ),
      ),
      body: Center(
        child: Card(
          elevation: AppDesignSystem.cardElevation,
          margin: EdgeInsets.all(AppDesignSystem.spaceLG),
          child: Padding(
            padding: EdgeInsets.all(AppDesignSystem.spaceLG),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: AppDesignSystem.iconSizeLG * 2,
                  color: AppDesignSystem.error,
                ),
                SizedBox(height: AppDesignSystem.spaceMD),
                Text('Seller not found', style: AppDesignSystem.headlineSmall),
                SizedBox(height: AppDesignSystem.spaceSM),
                Text(
                  'The seller profile could not be loaded.',
                  style: AppDesignSystem.bodyMedium.copyWith(
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: AppDesignSystem.spaceLG),
                FilledButton(
                  onPressed: () => context.pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppDesignSystem.primary,
                    foregroundColor: AppDesignSystem.onPrimary,
                  ),
                  child: const Text('Go Back'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNotFoundState(BuildContext context) {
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
      body: Center(child: Text('Seller not found')),
    );
  }

  Widget _buildSellerProfile(BuildContext context, SellerItem seller) {
    return CustomScrollView(
      slivers: [
        // Enhanced app bar with seller image
        _buildSellerAppBar(context, seller),

        // Seller information with trust indicators
        SliverToBoxAdapter(
          child: Container(
            color: AppDesignSystem.background,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Enhanced business header with trust indicators
                _buildBusinessHeader(seller),

                SizedBox(height: AppDesignSystem.spaceMD),

                // Trust & Safety section
                _buildTrustSection(seller),

                SizedBox(height: AppDesignSystem.spaceMD),

                // Business information
                _buildBusinessInfo(seller),

                SizedBox(height: AppDesignSystem.spaceMD),

                // Performance metrics
                _buildPerformanceMetrics(seller),

                SizedBox(height: AppDesignSystem.spaceMD),

                // Contact information
                _buildContactInfo(context, seller),

                SizedBox(height: AppDesignSystem.spaceMD),

                // Action buttons
                _buildActionButtons(context, seller),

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
                  imageUrl: seller.businessImages.first,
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
                            imageUrl: seller.businessImages[1],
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

          // Quick trust indicators
          TrustIndicators(
            isVerified: seller.isVerified,
            rating: 4.8,
            reviewCount: 2847,
            completedOrders: 15420,
            hasReturnPolicy: true,
            hasSecurePayment: true,
            yearsInBusiness: 5,
            showDetailed: false,
          ),
        ],
      ),
    );
  }

  Widget _buildTrustSection(SellerItem seller) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceLG),
      child: TrustIndicators(
        isVerified: seller.isVerified,
        rating: 4.8,
        reviewCount: 2847,
        completedOrders: 15420,
        verificationBadge: 'Business License #BL2023-4567',
        hasReturnPolicy: true,
        hasSecurePayment: true,
        businessLicense: 'BL2023-4567',
        yearsInBusiness: 5,
        showDetailed: true,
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
            value: seller.businessLocation,
          ),

          _buildInfoRow(
            icon: Icons.access_time,
            title: 'Business Hours',
            value: '9:00 AM - 6:00 PM (Mon-Fri)',
          ),

          _buildInfoRow(
            icon: Icons.language,
            title: 'Languages',
            value: 'English, Spanish, French',
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceMetrics(SellerItem seller) {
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
            'Performance Metrics',
            style: AppDesignSystem.titleMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: AppDesignSystem.spaceMD),

          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  'Response Time',
                  '< 2 hours',
                  Icons.schedule,
                  AppDesignSystem.success,
                ),
              ),
              SizedBox(width: AppDesignSystem.spaceSM),
              Expanded(
                child: _buildMetricCard(
                  'Order Accuracy',
                  '99.2%',
                  Icons.check_circle,
                  AppDesignSystem.success,
                ),
              ),
            ],
          ),

          SizedBox(height: AppDesignSystem.spaceSM),

          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  'Shipping Speed',
                  '1-2 days',
                  Icons.local_shipping,
                  AppDesignSystem.info,
                ),
              ),
              SizedBox(width: AppDesignSystem.spaceSM),
              Expanded(
                child: _buildMetricCard(
                  'Return Rate',
                  '< 1%',
                  Icons.assignment_return,
                  AppDesignSystem.success,
                ),
              ),
            ],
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
            value: seller.phone,
            onTap: () => _messageSeller(context, seller.id),
          ),

          _buildContactRow(
            icon: Icons.language,
            title: 'Website',
            value: 'www.example.com',
            onTap: () => _openWebsite('https://www.example.com'),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, SellerItem seller) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceLG),
      child: Column(
        children: [
          // Primary actions
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () {
                    context.push('/seller/${seller.id}');
                  },
                  icon: Icon(Icons.shopping_bag),
                  label: Text('View Products'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppDesignSystem.primary,
                    foregroundColor: AppDesignSystem.onPrimary,
                    padding: EdgeInsets.symmetric(
                      vertical: AppDesignSystem.spaceMD,
                    ),
                  ),
                ),
              ),
              SizedBox(width: AppDesignSystem.spaceSM),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _messageSeller(context, seller.id),
                  icon: Icon(Icons.chat),
                  label: Text('Chat'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppDesignSystem.primary,
                    side: BorderSide(color: AppDesignSystem.primary),
                    padding: EdgeInsets.symmetric(
                      vertical: AppDesignSystem.spaceMD,
                    ),
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: AppDesignSystem.spaceSM),

          // Secondary actions
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  onPressed: () => _followSeller(context, seller.id),
                  icon: Icon(Icons.favorite_border),
                  label: Text('Follow'),
                ),
              ),
              Expanded(
                child: TextButton.icon(
                  onPressed: () => _reportSeller(context, seller.id),
                  icon: Icon(Icons.report_outlined),
                  label: Text('Report'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Helpers

  Future<void> _openWebsite(String url) async {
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
      final messenger = ScaffoldMessenger.of(context);
      final reportsCount = await SellerService.reportSeller(
        sellerId,
        controller.text.trim(),
      );
      if (reportsCount != null) {
        // Refresh UI
        ref.invalidate(sellerProfileProvider(sellerId));
        if (context.mounted) {
          messenger.showSnackBar(
            SnackBar(content: Text('Reported • $reportsCount reports')),
          );
        }
      } else {
        if (context.mounted) {
          messenger.showSnackBar(SnackBar(content: Text('Failed to report')));
        }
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
      final messenger = ScaffoldMessenger.of(context);
      final ok = await SellerService.contactSeller(
        sellerId,
        subject: subjectController.text.trim(),
        message: bodyController.text.trim(),
      );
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

  Widget _buildMetricCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppDesignSystem.space2),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: AppDesignSystem.iconSizeMD),
          SizedBox(height: AppDesignSystem.spaceXS),
          Text(
            value,
            style: AppDesignSystem.bodyLarge.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: AppDesignSystem.bodySmall.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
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
final sellerProfileProvider = FutureProvider.family<SellerItem?, String>((
  ref,
  sellerId,
) async {
  return await SellerService.getSellerProfile(sellerId);
});
