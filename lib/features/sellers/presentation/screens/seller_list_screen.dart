import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/design/app_design_system.dart';
import '../../../../shared/providers/navigation_providers.dart';
import '../../../../shared/services/seller_service.dart';
import '../../../../shared/utils/image_url_resolver.dart';

/// Seller List Screen - displays all sellers in a specific category
class SellerListScreen extends ConsumerWidget {
  final String category;
  final String categoryDisplayName;

  const SellerListScreen({
    super.key,
    required this.category,
    required this.categoryDisplayName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sellersAsync = ref.watch(sellersByCategoryResultProvider(category));

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: AppBar(
        backgroundColor: AppDesignSystem.background,
        elevation: 0,
        title: Text(
          '$categoryDisplayName Sellers',
          style: AppDesignSystem.headlineSmall,
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: AppDesignSystem.onBackground),
          onPressed: () => context.pop(),
        ),
      ),
      body: sellersAsync.when(
        loading:
            () => Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    color: AppDesignSystem.primary,
                    strokeWidth: 2,
                  ),
                  SizedBox(height: AppDesignSystem.spaceMD),
                  Text('Loading sellers...', style: AppDesignSystem.bodyMedium),
                ],
              ),
            ),
        error:
            (error, stack) => Center(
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
                        'Error loading sellers',
                        style: AppDesignSystem.headlineSmall,
                      ),
                      SizedBox(height: AppDesignSystem.spaceSM),
                      Text(
                        error.toString(),
                        style: AppDesignSystem.bodyMedium.copyWith(
                          color: AppDesignSystem.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: AppDesignSystem.spaceLG),
                      FilledButton(
                        onPressed:
                            () => ref.refresh(
                              sellersByCategoryResultProvider(category),
                            ),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppDesignSystem.primary,
                          foregroundColor: AppDesignSystem.onPrimary,
                        ),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        data: (result) {
          final sellers = result.sellers;
          if (sellers.isEmpty) {
            return Center(
              child: Card(
                elevation: AppDesignSystem.cardElevation,
                margin: EdgeInsets.all(AppDesignSystem.spaceLG),
                child: Padding(
                  padding: EdgeInsets.all(AppDesignSystem.spaceLG),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.store_outlined,
                        size: AppDesignSystem.iconSizeLG * 2,
                        color: AppDesignSystem.onSurfaceVariant,
                      ),
                      SizedBox(height: AppDesignSystem.spaceMD),
                      Text(
                        'No sellers yet',
                        style: AppDesignSystem.headlineSmall,
                      ),
                      SizedBox(height: AppDesignSystem.spaceSM),
                      Text(
                        result.isFallback
                            ? 'No sellers found for ${result.requestedCategory}. Showing fallback category results.'
                            : 'No sellers are currently registered in the $categoryDisplayName category.',
                        style: AppDesignSystem.bodyMedium.copyWith(
                          color: AppDesignSystem.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          return Column(
            children: [
              if (result.isFallback)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(AppDesignSystem.spaceSM),
                  color: AppDesignSystem.warning.withValues(alpha: 0.12),
                  child: Text(
                    'Requested ${result.requestedCategory} is unsupported. Showing available sellers instead.',
                    style: AppDesignSystem.bodySmall.copyWith(
                      color: AppDesignSystem.onSurface,
                    ),
                  ),
                ),
              // Category header with seller count
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(AppDesignSystem.spaceMD),
                decoration: BoxDecoration(
                  color: AppDesignSystem.surfaceVariant,
                  border: Border(
                    bottom: BorderSide(
                      color: AppDesignSystem.outline.withValues(alpha: 0.2),
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${sellers.length} seller${sellers.length == 1 ? '' : 's'} in $categoryDisplayName',
                      style: AppDesignSystem.titleMedium,
                    ),
                    SizedBox(height: AppDesignSystem.spaceXS),
                    Text(
                      'Discover authentic Ethiopian ${categoryDisplayName.toLowerCase()} from verified sellers',
                      style: AppDesignSystem.bodySmall.copyWith(
                        color: AppDesignSystem.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),

              // Sellers grid
              Expanded(
                child: GridView.builder(
                  padding: EdgeInsets.all(AppDesignSystem.spaceMD),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount:
                        MediaQuery.of(context).size.width > 600 ? 3 : 2,
                    childAspectRatio: 0.75,
                    crossAxisSpacing: AppDesignSystem.spaceMD,
                    mainAxisSpacing: AppDesignSystem.spaceMD,
                  ),
                  itemCount: sellers.length,
                  itemBuilder: (context, index) {
                    final seller = sellers[index];
                    return _buildSellerCard(context, seller);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSellerCard(BuildContext context, SellerItem seller) {
    return Card(
      elevation: AppDesignSystem.cardElevation,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDesignSystem.space3),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDesignSystem.space3),
        onTap: () {
          context.push('/seller/${seller.id}');
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Business image
            Expanded(
              flex: 3,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(AppDesignSystem.space3),
                  ),
                  color: AppDesignSystem.surfaceVariant,
                ),
                child:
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
                                  size: AppDesignSystem.iconSizeLG,
                                  color: AppDesignSystem.onSurfaceVariant,
                                ),
                              ),
                        )
                        : Icon(
                          Icons.store_outlined,
                          size: AppDesignSystem.iconSizeLG,
                          color: AppDesignSystem.onSurfaceVariant,
                        ),
              ),
            ),

            // Seller info
            Expanded(
              flex: 2,
              child: Padding(
                padding: EdgeInsets.all(AppDesignSystem.spaceSM),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Verified badge and business name
                    Row(
                      children: [
                        if (seller.isVerified)
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: AppDesignSystem.spaceXS,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppDesignSystem.success,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'VERIFIED',
                              style: AppDesignSystem.labelSmall.copyWith(
                                color: AppDesignSystem.onPrimary,
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        SizedBox(width: AppDesignSystem.spaceXS),
                        Expanded(
                          child: Text(
                            seller.businessName,
                            style: AppDesignSystem.titleSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: AppDesignSystem.spaceXS),

                    // Rating and sales
                    Row(
                      children: [
                        Icon(
                          Icons.star,
                          size: 14,
                          color: AppDesignSystem.warning,
                        ),
                        SizedBox(width: 2),
                        Text(
                          seller.rating.toStringAsFixed(1),
                          style: AppDesignSystem.bodySmall,
                        ),
                        SizedBox(width: AppDesignSystem.spaceXS),
                        Text(
                          '(${seller.totalSales} sales)',
                          style: AppDesignSystem.bodySmall.copyWith(
                            color: AppDesignSystem.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),

                    SizedBox(height: AppDesignSystem.spaceXS),

                    // Specialties
                    if (seller.specialties.isNotEmpty)
                      Text(
                        seller.specialties.take(2).join(' • '),
                        style: AppDesignSystem.bodySmall.copyWith(
                          color: AppDesignSystem.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
}
