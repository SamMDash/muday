import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/design/app_design_system.dart';
import '../../../../shared/services/seller_service.dart';

/// Seller Profile Provider - gets a specific seller's profile
final sellerProfileProvider = FutureProvider.family<SellerItem?, String>((ref, sellerId) async {
  return await SellerService.getSellerProfile(sellerId);
});

/// Seller Profile Screen - displays detailed seller information and their products
class SellerProfileScreen extends ConsumerWidget {
  final String sellerId;

  const SellerProfileScreen({
    super.key,
    required this.sellerId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sellerAsync = ref.watch(sellerProfileProvider(sellerId));

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      body: sellerAsync.when(
        loading: () => Scaffold(
          backgroundColor: AppDesignSystem.background,
          appBar: AppBar(
            backgroundColor: AppDesignSystem.background,
            elevation: 0,
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back_ios,
                color: AppDesignSystem.onBackground,
              ),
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
        ),
        error: (error, stack) => Scaffold(
          backgroundColor: AppDesignSystem.background,
          appBar: AppBar(
            backgroundColor: AppDesignSystem.background,
            elevation: 0,
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back_ios,
                color: AppDesignSystem.onBackground,
              ),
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
                    Text(
                      'Seller not found',
                      style: AppDesignSystem.headlineSmall,
                    ),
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
        ),
        data: (seller) {
          if (seller == null) {
            return Scaffold(
              backgroundColor: AppDesignSystem.background,
              appBar: AppBar(
                backgroundColor: AppDesignSystem.background,
                elevation: 0,
                leading: IconButton(
                  icon: Icon(
                    Icons.arrow_back_ios,
                    color: AppDesignSystem.onBackground,
                  ),
                  onPressed: () => context.pop(),
                ),
              ),
              body: Center(
                child: Text('Seller not found'),
              ),
            );
          }

          return CustomScrollView(
            slivers: [
              // App bar with seller image
              SliverAppBar(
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
                flexibleSpace: FlexibleSpaceBar(
                  background: seller.businessImages.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: seller.businessImages.first,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: AppDesignSystem.surfaceVariant,
                            child: Center(
                              child: CircularProgressIndicator(
                                color: AppDesignSystem.primary,
                                strokeWidth: 2,
                              ),
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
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
                ),
              ),

              // Seller information
              SliverToBoxAdapter(
                child: Container(
                  color: AppDesignSystem.background,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Business header
                      Container(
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
                            // Business name and verification
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    seller.businessName,
                                    style: AppDesignSystem.headlineSmall,
                                  ),
                                ),
                                if (seller.isVerified)
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: AppDesignSystem.spaceSM,
                                      vertical: AppDesignSystem.spaceXS,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppDesignSystem.success,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.verified,
                                          size: 16,
                                          color: AppDesignSystem.onPrimary,
                                        ),
                                        SizedBox(width: AppDesignSystem.spaceXS),
                                        Text(
                                          'VERIFIED',
                                          style: AppDesignSystem.labelSmall.copyWith(
                                            color: AppDesignSystem.onPrimary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                            
                            SizedBox(height: AppDesignSystem.spaceSM),
                            
                            // Category badge
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: AppDesignSystem.spaceSM,
                                vertical: AppDesignSystem.spaceXS,
                              ),
                              decoration: BoxDecoration(
                                color: AppDesignSystem.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: AppDesignSystem.primary.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Text(
                                seller.businessCategory,
                                style: AppDesignSystem.labelMedium.copyWith(
                                  color: AppDesignSystem.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            
                            SizedBox(height: AppDesignSystem.spaceMD),
                            
                            // Rating and stats
                            Row(
                              children: [
                                // Rating
                                Row(
                                  children: [
                                    Icon(
                                      Icons.star,
                                      size: 20,
                                      color: AppDesignSystem.warning,
                                    ),
                                    SizedBox(width: AppDesignSystem.spaceXS),
                                    Text(
                                      seller.rating.toStringAsFixed(1),
                                      style: AppDesignSystem.titleMedium,
                                    ),
                                  ],
                                ),
                                
                                SizedBox(width: AppDesignSystem.spaceLG),
                                
                                // Sales count
                                Row(
                                  children: [
                                    Icon(
                                      Icons.shopping_bag_outlined,
                                      size: 20,
                                      color: AppDesignSystem.onSurfaceVariant,
                                    ),
                                    SizedBox(width: AppDesignSystem.spaceXS),
                                    Text(
                                      '${seller.totalSales} sales',
                                      style: AppDesignSystem.titleMedium.copyWith(
                                        color: AppDesignSystem.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            
                            // Business description
                            if (seller.businessDescription != null) ...[
                              SizedBox(height: AppDesignSystem.spaceMD),
                              Text(
                                seller.businessDescription!,
                                style: AppDesignSystem.bodyMedium.copyWith(
                                  color: AppDesignSystem.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      
                      SizedBox(height: AppDesignSystem.spaceMD),
                      
                      // Business details sections
                      _buildBusinessDetailsSection(seller),
                      
                      SizedBox(height: AppDesignSystem.spaceMD),
                      
                      // Contact and social media
                      _buildContactSection(seller),
                      
                      SizedBox(height: AppDesignSystem.spaceMD),
                      
                      // Products section placeholder
                      _buildProductsSection(seller),
                      
                      SizedBox(height: AppDesignSystem.spaceLG * 2),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBusinessDetailsSection(SellerItem seller) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceMD),
      padding: EdgeInsets.all(AppDesignSystem.spaceLG),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(AppDesignSystem.space3),
        border: Border.all(
          color: AppDesignSystem.outline.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Business Details',
            style: AppDesignSystem.titleMedium,
          ),
          SizedBox(height: AppDesignSystem.spaceMD),
          
          // Established year
          if (seller.establishedYear != null)
            _buildDetailRow(
              icon: Icons.calendar_today_outlined,
              label: 'Established',
              value: seller.establishedYear.toString(),
            ),
          
          // Specialties
          if (seller.specialties.isNotEmpty) ...[
            SizedBox(height: AppDesignSystem.spaceSM),
            _buildDetailRow(
              icon: Icons.star_outline,
              label: 'Specialties',
              value: seller.specialties.join(', '),
            ),
          ],
          
          // Location
          if (seller.businessAddress.isNotEmpty) ...[
            SizedBox(height: AppDesignSystem.spaceSM),
            _buildDetailRow(
              icon: Icons.location_on_outlined,
              label: 'Location',
              value: [
                seller.businessAddress['city'],
                seller.businessAddress['region'],
              ].where((e) => e != null && e.isNotEmpty).join(', '),
            ),
          ],
          
          // Joined marketplace
          if (seller.joinedMarketplaceAt != null) ...[
            SizedBox(height: AppDesignSystem.spaceSM),
            _buildDetailRow(
              icon: Icons.store_outlined,
              label: 'Joined marketplace',
              value: _formatDate(seller.joinedMarketplaceAt!),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildContactSection(SellerItem seller) {
    final hasContact = seller.businessAddress['phone']?.isNotEmpty == true ||
        seller.socialMedia.isNotEmpty;
        
    if (!hasContact) return const SizedBox.shrink();
    
    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceMD),
      padding: EdgeInsets.all(AppDesignSystem.spaceLG),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(AppDesignSystem.space3),
        border: Border.all(
          color: AppDesignSystem.outline.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Contact & Social',
            style: AppDesignSystem.titleMedium,
          ),
          SizedBox(height: AppDesignSystem.spaceMD),
          
          // Phone
          if (seller.businessAddress['phone']?.isNotEmpty == true)
            _buildDetailRow(
              icon: Icons.phone_outlined,
              label: 'Phone',
              value: seller.businessAddress['phone']!,
            ),
          
          // Social media
          if (seller.socialMedia.isNotEmpty) ...[
            SizedBox(height: AppDesignSystem.spaceSM),
            Row(
              children: [
                Icon(
                  Icons.share_outlined,
                  size: 20,
                  color: AppDesignSystem.onSurfaceVariant,
                ),
                SizedBox(width: AppDesignSystem.spaceSM),
                Text(
                  'Social Media',
                  style: AppDesignSystem.bodyMedium.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            SizedBox(height: AppDesignSystem.spaceXS),
            Wrap(
              spacing: AppDesignSystem.spaceSM,
              children: seller.socialMedia.entries.map((entry) {
                return Chip(
                  label: Text(
                    '@${entry.value}',
                    style: AppDesignSystem.bodySmall,
                  ),
                  avatar: Icon(
                    _getSocialIcon(entry.key),
                    size: 16,
                  ),
                  backgroundColor: AppDesignSystem.surfaceVariant,
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProductsSection(SellerItem seller) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceMD),
      padding: EdgeInsets.all(AppDesignSystem.spaceLG),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(AppDesignSystem.space3),
        border: Border.all(
          color: AppDesignSystem.outline.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Products',
                style: AppDesignSystem.titleMedium,
              ),
              TextButton(
                onPressed: () {
                  // Navigate to seller's products
                },
                child: Text('View All'),
              ),
            ],
          ),
          SizedBox(height: AppDesignSystem.spaceMD),
          
          // Placeholder for products grid
          Container(
            height: 200,
            decoration: BoxDecoration(
              color: AppDesignSystem.surfaceVariant,
              borderRadius: BorderRadius.circular(AppDesignSystem.space2),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: AppDesignSystem.iconSizeLG,
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                  SizedBox(height: AppDesignSystem.spaceSM),
                  Text(
                    'Products coming soon',
                    style: AppDesignSystem.bodyMedium.copyWith(
                      color: AppDesignSystem.onSurfaceVariant,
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

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 20,
          color: AppDesignSystem.onSurfaceVariant,
        ),
        SizedBox(width: AppDesignSystem.spaceSM),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppDesignSystem.bodyMedium.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                value,
                style: AppDesignSystem.bodyMedium.copyWith(
                  color: AppDesignSystem.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  IconData _getSocialIcon(String platform) {
    switch (platform.toLowerCase()) {
      case 'instagram':
        return Icons.camera_alt_outlined;
      case 'facebook':
        return Icons.facebook_outlined;
      case 'telegram':
        return Icons.telegram_outlined;
      default:
        return Icons.link_outlined;
    }
  }
}