import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/shared/models/navigation_model.dart';
import 'package:zemen/shared/providers/navigation_providers.dart';
import 'package:zemen/shared/services/navigation_service.dart';

import 'product_grid_screen.dart';

class ShopScreen extends ConsumerWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final primaryAsync = ref.watch(primaryCategoryProvider);

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: AppBar(title: const Text('Shop')),
      body: primaryAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:
            (error, stack) => _ErrorState(
              title: 'Failed to load categories',
              onRetry: () => ref.invalidate(primaryCategoryProvider),
            ),
        data: (primaryCategories) {
          return ListView.separated(
            padding: EdgeInsets.all(AppDesignSystem.spaceMD),
            itemCount: primaryCategories.length,
            separatorBuilder:
                (_, __) => SizedBox(height: AppDesignSystem.spaceSM),
            itemBuilder: (context, index) {
              final primary = primaryCategories[index];
              return Card(
                child: ListTile(
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: AppDesignSystem.spaceMD,
                    vertical: AppDesignSystem.spaceSM,
                  ),
                  title: Text(
                    primary.name,
                    style: AppDesignSystem.titleMedium.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    primary.description ?? 'Browse ${primary.name}',
                    style: AppDesignSystem.bodySmall.copyWith(
                      color: AppDesignSystem.onSurfaceVariant,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Icon(
                    Icons.chevron_right,
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder:
                            (_) => _SecondaryCategoryScreen(primary: primary),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _SecondaryCategoryScreen extends StatelessWidget {
  final CatalogItem primary;

  const _SecondaryCategoryScreen({required this.primary});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: AppBar(title: Text(primary.name)),
      body: FutureBuilder<List<CatalogItem>>(
        future: NavigationService.getSecondaryCategories(primary.name),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _ErrorState(
              title: 'Failed to load subcategories',
              onRetry:
                  () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder:
                          (_) => _SecondaryCategoryScreen(primary: primary),
                    ),
                  ),
            );
          }

          final secondary = snapshot.data ?? [];
          if (secondary.isEmpty) {
            return _EmptyState(message: 'No subcategories available.');
          }

          return ListView.separated(
            padding: EdgeInsets.all(AppDesignSystem.spaceMD),
            itemCount: secondary.length,
            separatorBuilder:
                (_, __) => SizedBox(height: AppDesignSystem.spaceSM),
            itemBuilder: (context, index) {
              final sub = secondary[index];
              return Card(
                child: ListTile(
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: AppDesignSystem.spaceMD,
                    vertical: AppDesignSystem.spaceSM,
                  ),
                  title: Text(
                    sub.name,
                    style: AppDesignSystem.titleSmall.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    sub.description ?? 'Browse products',
                    style: AppDesignSystem.bodySmall.copyWith(
                      color: AppDesignSystem.onSurfaceVariant,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Icon(
                    Icons.chevron_right,
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder:
                            (_) => _TertiaryOrProductScreen(
                              primaryName: primary.name,
                              secondaryName: sub.name,
                            ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _TertiaryOrProductScreen extends StatelessWidget {
  final String primaryName;
  final String secondaryName;

  const _TertiaryOrProductScreen({
    required this.primaryName,
    required this.secondaryName,
  });

  @override
  Widget build(BuildContext context) {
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

        // Current navigation service returns no tertiary for simplified structure,
        // so go directly to product list when tertiary is empty.
        if (tertiary.isEmpty) {
          return ProductGridScreen(brand: primaryName, category: secondaryName);
        }

        return Scaffold(
          backgroundColor: AppDesignSystem.background,
          appBar: AppBar(title: Text(secondaryName)),
          body: ListView.separated(
            padding: EdgeInsets.all(AppDesignSystem.spaceMD),
            itemCount: tertiary.length,
            separatorBuilder:
                (_, __) => SizedBox(height: AppDesignSystem.spaceSM),
            itemBuilder: (context, index) {
              final item = tertiary[index];
              return Card(
                child: ListTile(
                  title: Text(item.name),
                  subtitle: Text(
                    item.description ?? 'Browse products',
                    style: AppDesignSystem.bodySmall.copyWith(
                      color: AppDesignSystem.onSurfaceVariant,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right,
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder:
                            (_) => ProductGridScreen(
                              brand: primaryName,
                              category: secondaryName,
                              subcategory: item.name,
                            ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        );
      },
    );
  }
}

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
          Icon(Icons.error_outline, size: 56, color: AppDesignSystem.error),
          SizedBox(height: AppDesignSystem.spaceMD),
          Text(title, style: AppDesignSystem.titleMedium),
          SizedBox(height: AppDesignSystem.spaceMD),
          FilledButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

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
