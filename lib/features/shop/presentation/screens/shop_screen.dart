import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/app/theme/theme_provider.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';
import 'package:zemen/shared/models/navigation_model.dart';
import 'package:zemen/shared/providers/navigation_providers.dart';
import 'package:zemen/shared/services/navigation_service.dart';
import 'package:zemen/features/auth/presentation/widgets/registration_fee_modal_sheet.dart';

import 'product_grid_screen.dart';

// ---------------------------------------------------------------------------
// Image mapping: matches primary category names to their asset images
// ---------------------------------------------------------------------------
String _categoryImage(String name) {
  final upper = name.toUpperCase();
  if (upper.contains('KEMIS') || upper.contains('HABESHA')) {
    return 'assets/images/kemis.png';
  } else if (upper.contains('LEATHER')) {
    return 'assets/images/leather.png';
  } else if (upper.contains('CHIFFON')) {
    return 'assets/images/chiffon.png';
  } else if (upper.contains('JEWEL')) {
    return 'assets/images/jewellery.png';
  } else {
    return 'assets/images/mesob.png';
  }
}

// ---------------------------------------------------------------------------
// ShopScreen
// ---------------------------------------------------------------------------
class ShopScreen extends ConsumerWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Subscribe to theme changes because this screen uses static design tokens.
    ref.watch(isDarkModeProvider);
    final primaryAsync = ref.watch(primaryCategoryProvider);
    final isDesktop = WebLayout.isDesktopWeb(context);

    if (isDesktop) {
      return Scaffold(
        backgroundColor: AppDesignSystem.background,
        body: primaryAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => _ErrorState(
            title: 'Failed to load categories',
            onRetry: () => ref.invalidate(primaryCategoryProvider),
          ),
          data: (primaryCategories) =>
              _buildDesktopShopScreen(context, primaryCategories),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: AppBar(
        backgroundColor: AppDesignSystem.background,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Shop',
          style: AppDesignSystem.headlineSmall.copyWith(
            color: AppDesignSystem.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Stack(
        children: [
          // ── Ethiopian pattern background ──────────────────────────────────


          // ── Category list ─────────────────────────────────────────────────
          SafeArea(
            child: primaryAsync.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (error, stack) => _ErrorState(
                title: 'Failed to load categories',
                onRetry: () => ref.invalidate(primaryCategoryProvider),
              ),
              data: (primaryCategories) {
                if (primaryCategories.isEmpty) {
                  return const _EmptyState(
                      message: 'No categories available.');
                }
                return Column(
                  children: [
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 20,
                        ),
                        itemCount: primaryCategories.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 14),
                        itemBuilder: (context, index) {
                          final primary = primaryCategories[index];
                          return _CategoryCard(
                            item: primary,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      _SecondaryCategoryScreen(primary: primary),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopShopScreen(
    BuildContext context,
    List<CatalogItem> categories,
  ) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Desktop Category Hero Banner
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: WebLayout.contentMaxWidth,
              ),
              child: Container(
                margin: EdgeInsets.fromLTRB(AppDesignSystem.getResponsivePadding(context).left, 16, AppDesignSystem.getResponsivePadding(context).left, 12),
                padding:
                    const EdgeInsets.symmetric(horizontal: 40, vertical: 36),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppDesignSystem.warmBrown,
                      AppDesignSystem.primaryPressed,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppDesignSystem.warmGold,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'COLLECTIONS DIRECTORY',
                              style: TextStyle(
                                color: Colors.black,
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'ETHIOPIAN CRAFT, RECONSIDERED',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Explore Habesha clothing, chiffon, leather goods and jewellery through one considered catalogue.',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 14,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 32),
                    Expanded(
                      flex: 2,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.asset(
                          'assets/images/kemis.png',
                          height: 160,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Categories Grid
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: WebLayout.contentMaxWidth,
              ),
              child: Padding(
                padding:
                    EdgeInsets.symmetric(horizontal: AppDesignSystem.getResponsivePadding(context).left, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'ALL CATEGORIES',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.0,
                            color: AppDesignSystem.heading,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${categories.length} Collections',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppDesignSystem.onSurfaceSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 24,
                        mainAxisSpacing: 24,
                        childAspectRatio: 1.35,
                      ),
                      itemCount: categories.length,
                      itemBuilder: (context, index) {
                        final cat = categories[index];
                        final imagePath = _categoryImage(cat.name);
                        return InkWell(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    _SecondaryCategoryScreen(primary: cat),
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppDesignSystem.surface,
                              borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.06),
                                  blurRadius: 14,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                              border: Border.all(color: AppDesignSystem.outlineVariant),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: Image.asset(
                                    imagePath,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      color: AppDesignSystem.surfaceContainerHigh,
                                    ),
                                  ),
                                ),
                                Positioned.fill(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.transparent,
                                          Colors.black.withValues(alpha: 0.85),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: 20,
                                  right: 20,
                                  bottom: 20,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        cat.name.toUpperCase(),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 1.0,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Text(
                                            cat.description?.isNotEmpty == true
                                                ? cat.description!
                                                : 'Explore Collection',
                                            style: TextStyle(
                                              color: Colors.white
                                                  .withValues(alpha: 0.8),
                                              fontSize: 12,
                                            ),
                                          ),
                                          const Spacer(),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppDesignSystem.warmGold
                                                  .withValues(alpha: 0.18),
                                              border: Border.all(
                                                color: AppDesignSystem.warmGold
                                                    .withValues(alpha: 0.42),
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  'VIEW',
                                                  style: TextStyle(
                                                    color: Colors.black,
                                                    fontSize: 10,
                                                    fontWeight:
                                                        FontWeight.w900,
                                                  ),
                                                ),
                                                SizedBox(width: 4),
                                                Icon(
                                                  Icons.arrow_forward,
                                                  size: 12,
                                                  color: Colors.black,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 48),
          const WebFooter(),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Category Card – matches the shop.png card design
// ---------------------------------------------------------------------------
class _CategoryCard extends StatelessWidget {
  final CatalogItem item;
  final VoidCallback onTap;

  const _CategoryCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final imagePath = _categoryImage(item.name);
    final subtitle = item.description?.isNotEmpty == true
        ? item.description!
        : 'Browse ${item.name.toUpperCase()}';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppDesignSystem.warmGold.withValues(
            alpha: isDark ? 0.12 : 0.075,
          ),
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
          border: Border.all(
            color: AppDesignSystem.warmGold.withValues(
              alpha: isDark ? 0.30 : 0.24,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: AppDesignSystem.warmGold.withValues(alpha: 0.035),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            // ── Circular image ──────────────────────────────────────────
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppDesignSystem.surfaceContainerHigh,
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset(
                imagePath,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.category_outlined,
                  size: 36,
                  color: AppDesignSystem.warmBeige,
                ),
              ),
            ),

            const SizedBox(width: 16),

            // ── Text content ────────────────────────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name.toUpperCase(),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppDesignSystem.heading,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: AppDesignSystem.onSurfaceSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // ── Chevron ─────────────────────────────────────────────────
            Icon(
              Icons.chevron_right_rounded,
              color: AppDesignSystem.warmGold,
              size: 26,
            ),
          ],
        ),
      ),
    );
  }
}

class _ShopLimitedAccessBanner extends StatelessWidget {
  final bool isPendingFee;

  const _ShopLimitedAccessBanner({required this.isPendingFee});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(2, 16, 2, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
        border: Border.all(color: AppDesignSystem.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppDesignSystem.primary,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Icon(Icons.lock_outline, color: AppDesignSystem.onPrimary, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isPendingFee ? 'Payment required to unlock buying' : 'Browse only mode',
                  style: AppDesignSystem.labelLarge.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppDesignSystem.heading,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'You can explore categories and products, but wishlist, add-to-cart, and checkout stay locked until payment is completed.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppDesignSystem.onSurfaceVariant,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Secondary Category Screen
// ---------------------------------------------------------------------------
class _SecondaryCategoryScreen extends ConsumerWidget {
  final CatalogItem primary;

  const _SecondaryCategoryScreen({required this.primary});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authServiceProvider);
    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          primary.name.toUpperCase(),
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppDesignSystem.heading,
          ),
        ),
      ),
      body: Stack(
        children: [

          SafeArea(
            child: FutureBuilder<List<CatalogItem>>(
              future: NavigationService.getSecondaryCategories(primary.name),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return _ErrorState(
                    title: 'Failed to load subcategories',
                    onRetry: () => Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) =>
                            _SecondaryCategoryScreen(primary: primary),
                      ),
                    ),
                  );
                }

                final secondary = snapshot.data ?? [];
                if (secondary.isEmpty) {
                  return const _EmptyState(
                      message: 'No subcategories available.');
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 2, vertical: 20),
                  itemCount: secondary.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (context, index) {
                    final sub = secondary[index];
                    return _SubCategoryCard(
                      name: sub.name,
                      description: sub.description,
                      onTap: () {
                        if ((authState.pendingRegistrationFee || authState.hasLimitedAccess) && index > 0) {
                          showRegistrationFeeModalSheet(context);
                          return;
                        }
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => _TertiaryOrProductScreen(
                              primaryName: primary.name,
                              secondaryName: sub.name,
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// SubCategory Card
// ---------------------------------------------------------------------------
class _SubCategoryCard extends StatelessWidget {
  final String name;
  final String? description;
  final VoidCallback onTap;

  const _SubCategoryCard({
    required this.name,
    required this.onTap,
    this.description,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppDesignSystem.warmGold.withValues(
            alpha: isDark ? 0.11 : 0.065,
          ),
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
          border: Border.all(
            color: AppDesignSystem.warmGold.withValues(
              alpha: isDark ? 0.28 : 0.22,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: AppDesignSystem.warmGold.withValues(alpha: 0.025),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name.toUpperCase(),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppDesignSystem.heading,
                      letterSpacing: 0.4,
                    ),
                  ),
                  if (description != null && description!.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      description!,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppDesignSystem.onSurfaceSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: AppDesignSystem.warmGold,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tertiary or Product Screen
// ---------------------------------------------------------------------------
class _TertiaryOrProductScreen extends ConsumerWidget {
  final String primaryName;
  final String secondaryName;

  const _TertiaryOrProductScreen({
    required this.primaryName,
    required this.secondaryName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authServiceProvider);
    return FutureBuilder<List<CatalogItem>>(
      future: NavigationService.getTertiaryCategories(
        primaryName,
        secondaryName,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final tertiary = snapshot.data ?? [];

        if (tertiary.isEmpty) {
          return ProductGridScreen(
              brand: primaryName, category: secondaryName);
        }

        return Scaffold(
          backgroundColor: AppDesignSystem.background,
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
            title: Text(
              secondaryName.toUpperCase(),
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppDesignSystem.heading,
              ),
            ),
          ),
          body: Stack(
            children: [

              SafeArea(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 2, vertical: 20),
                  itemCount: tertiary.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (context, index) {
                    final item = tertiary[index];
                    return _SubCategoryCard(
                      name: item.name,
                      description: item.description,
                      onTap: () {
                        if ((authState.pendingRegistrationFee || authState.hasLimitedAccess) && index > 0) {
                          showRegistrationFeeModalSheet(context);
                          return;
                        }
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ProductGridScreen(
                              brand: primaryName,
                              category: secondaryName,
                              subcategory: item.name,
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Error State
// ---------------------------------------------------------------------------
class _ErrorState extends StatelessWidget {
  final String title;
  final VoidCallback onRetry;

  const _ErrorState({required this.title, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline,
              size: 56, color: AppDesignSystem.error),
          const SizedBox(height: 16),
          Text(title, style: AppDesignSystem.titleMedium),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Empty State
// ---------------------------------------------------------------------------
class _EmptyState extends StatelessWidget {
  final String message;

  const _EmptyState({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        message,
        style: AppDesignSystem.bodyMedium.copyWith(
          color: AppDesignSystem.onSurfaceVariant,
        ),
      ),
    );
  }
}
