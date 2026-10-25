import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/design/app_design_system.dart';
import '../../../../shared/providers/navigation_providers.dart';
import '../../../../shared/services/seller_service.dart';
import '../widgets/trust_indicators.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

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

          Column(
            children: [
              _buildAppBar(context),
              Expanded(
                child: sellersAsync.when(
                  loading: () => _buildLoadingState(),
                  error: (error, stack) => _buildErrorState(ref, error),
                  data: (result) => _buildSellersGrid(context, result),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
          decoration: const BoxDecoration(
            color: Colors.transparent,
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: Text(
              categoryDisplayName.toUpperCase(),
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.warmBrown,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppDesignSystem.warmBrown, size: 20),
              onPressed: () => context.pop(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: AppDesignSystem.warmGold, strokeWidth: 3),
          const SizedBox(height: 16),
          Text('Summoning Artisans...', style: AppDesignSystem.bodyMedium.copyWith(color: AppDesignSystem.warmBrown)),
        ],
      ),
    );
  }

  Widget _buildErrorState(WidgetRef ref, Object error) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppDesignSystem.error.withValues(alpha: 0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, size: 64, color: AppDesignSystem.error),
            const SizedBox(height: 16),
            Text('Connectivity Interrupted', style: AppDesignSystem.titleMedium.copyWith(color: AppDesignSystem.error)),
            const SizedBox(height: 8),
            Text(error.toString(), textAlign: TextAlign.center, style: AppDesignSystem.bodySmall),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => ref.refresh(sellersByCategoryResultProvider(category)),
              style: FilledButton.styleFrom(backgroundColor: AppDesignSystem. warmGold),
              child: const Text('Retry Connection', style: TextStyle(color: Colors.black87)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSellersGrid(BuildContext context, dynamic result) {
    final sellers = result.sellers;
    final isDesktop = WebLayout.isDesktopWeb(context);
    
    if (sellers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.storefront_rounded, size: 80, color: AppDesignSystem.warmBrown.withValues(alpha: 0.3)),
            const SizedBox(height: 16),
            Text('No Artisans Found', style: AppDesignSystem.titleMedium.copyWith(color: AppDesignSystem.warmBrown)),
          ],
        ),
      );
    }

    final int crossAxisCount = isDesktop ? 4 : (MediaQuery.of(context).size.width > 600 ? 3 : 2);

    return CustomScrollView(
      slivers: [
        if (result.isFallback)
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, size: 14, color: AppDesignSystem.warmGold),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Curated alternatives for you',
                      style: AppDesignSystem.labelSmall.copyWith(color: AppDesignSystem.warmBrown),
                    ),
                  ),
                ],
              ),
            ),
          ),
        
        // Count Header
        SliverToBoxAdapter(
          child: WebLayout.constrain(
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 32 : 16,
                vertical: 20,
              ),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: AppDesignSystem.warmGold.withValues(alpha: 0.1))),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${sellers.length} Elite Brands',
                    style: AppDesignSystem.labelLarge.copyWith(fontWeight: FontWeight.w900, color: AppDesignSystem.warmBrown),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Hand-picked specialists in $categoryDisplayName',
                    style: AppDesignSystem.bodySmall.copyWith(color: AppDesignSystem.warmBrown.withValues(alpha: 0.6)),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Grid
        SliverToBoxAdapter(
          child: WebLayout.constrain(
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 32 : 16,
                vertical: 20,
              ),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  childAspectRatio: isDesktop ? 0.95 : 0.85,
                  crossAxisSpacing: 18,
                  mainAxisSpacing: 18,
                ),
                itemCount: sellers.length,
                itemBuilder: (context, index) => _buildSellerCard(context, sellers[index]),
              ),
            ),
          ),
        ),

        if (isDesktop)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(top: 48),
              child: WebFooter(),
            ),
          ),
      ],
    );
  }

  Widget _buildSellerCard(BuildContext context, SellerItem seller) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
            ),
            child: InkWell(
              onTap: () => context.pushNamed(
                'sellerProfile',
                pathParameters: {'id': seller.id.trim()},
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Image Section
                  Expanded(
                    flex: 3,
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        border: Border(bottom: BorderSide(color: AppDesignSystem.warmGold.withValues(alpha: 0.1))),
                      ),
                      child: seller.primaryImageUrl != null
                          ? CachedNetworkImage(
                              imageUrl: seller.primaryImageUrl!,
                              fit: BoxFit.cover,
                            )
                          : const Icon(Icons.storefront_rounded, color: AppDesignSystem.warmBrown, size: 40),
                    ),
                  ),
                  // Info Section
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  seller.businessName,
                                  style: AppDesignSystem.labelLarge.copyWith(fontWeight: FontWeight.w900, color: AppDesignSystem.warmBrown),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                                  if (seller.isVerified) const SellerVerificationBadge(compact: true),
                                                          if (seller.registrationType == 'self-registered' && seller.approvalStatus == 'pending')
                                                            Container(
                                                              margin: const EdgeInsets.only(left: 6),
                                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                              decoration: BoxDecoration(
                                                                color: AppDesignSystem.warmGold.withValues(alpha: 0.15),
                                                                borderRadius: BorderRadius.circular(4),
                                                              ),
                                                              child: Text(
                                                                'Pending',
                                                                style: AppDesignSystem.labelSmall.copyWith(
                                                                  color: AppDesignSystem.warmGold,
                                                                  fontWeight: FontWeight.w700,
                                                                  fontSize: 10,
                                                                ),
                                                              ),
                                                            ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.star_rounded, size: 14, color: AppDesignSystem.warmGold),
                              const SizedBox(width: 2),
                              Text(
                                seller.rating.toStringAsFixed(1),
                                style: AppDesignSystem.labelSmall.copyWith(fontWeight: FontWeight.w900),
                              ),
                              const Spacer(),
                              Text(
                                '${seller.totalSales} items sold',
                                style: AppDesignSystem.labelSmall.copyWith(color: AppDesignSystem.warmBrown.withValues(alpha: 0.5)),
                              ),
                            ],
                          ),
                          const Spacer(),
                          if (seller.specialties.isNotEmpty)
                            Text(
                              seller.specialties.join(' • '),
                              style: AppDesignSystem.labelSmall.copyWith(color: AppDesignSystem.warmGold, fontWeight: FontWeight.w600),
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
          ),
        ),
      ),
    );
  }
}
