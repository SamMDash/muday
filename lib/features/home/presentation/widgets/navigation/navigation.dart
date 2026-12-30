import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../shared/models/navigation_model.dart';
import '../../../../../shared/providers/navigation_providers.dart';
import '../../../../../shared/services/logger_service.dart';
import '../../../../../core/design/app_design_system.dart';
import '../../../../../core/design/muday_brand_tokens.dart';

/// CatalogNavigation displays hierarchical category navigation for products.
/// Uses LoggerService for error handling.
class CatalogNavigation extends ConsumerStatefulWidget {
  final List<CatalogItem> categories;
  final bool showTertiaryCategories;

  const CatalogNavigation({
    super.key,
    required this.categories,
    this.showTertiaryCategories = true,
  });

  @override
  ConsumerState<CatalogNavigation> createState() => _CatalogNavigationState();
}

class _CatalogNavigationState extends ConsumerState<CatalogNavigation> {
  final ScrollController _scrollController = ScrollController();
  final Map<String, GlobalKey> _itemKeys = {};

  @override
  void initState() {
    super.initState();
    for (final c in widget.categories) {
      _itemKeys[c.name] = GlobalKey();
    }
  }

  @override
  void didUpdateWidget(covariant CatalogNavigation oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Ensure keys exist for any new categories
    for (final c in widget.categories) {
      _itemKeys.putIfAbsent(c.name, () => GlobalKey());
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToSelected(String? name) {
    if (name == null) return;
    final key = _itemKeys[name];
    if (key == null) return;
    final renderObject = key.currentContext?.findRenderObject();
    if (renderObject == null || !_scrollController.hasClients) return;
    _scrollController.position.ensureVisible(
      renderObject,
      duration: const Duration(milliseconds: 300),
      alignment: 0.5,
      curve: Curves.easeOutQuart,
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedSecondaryCategory = ref.watch(
      selectedSecondaryCategoryProvider,
    );

    // Keep the selected item centered when it changes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToSelected(selectedSecondaryCategory);
    });

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Secondary Categories (modernized)
        _buildSecondaryCategories(context, ref),

        // Tertiary Categories
        if (widget.showTertiaryCategories && selectedSecondaryCategory != null)
          _buildTertiaryCategories(context, ref),
      ],
    );
  }

  Widget _buildSecondaryCategories(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final selectedColor = isDark
        ? MudayBrandTokens.champagne
        : MudayBrandTokens.ink;
    final unselectedColor = isDark
        ? AppDesignSystem.darkOnSurfaceVariant
        : AppDesignSystem.onSurfaceVariant;
    final indicatorColor = isDark
        ? MudayBrandTokens.champagne
        : MudayBrandTokens.antiqueGold;

    return SizedBox(
      height: 42,
      child: ListView(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        physics: const BouncingScrollPhysics(),
        children: [
          // "All" is the default state: no secondary or tertiary filter.
          Builder(
            builder: (context) {
              final isSelected = ref.watch(selectedSecondaryCategoryProvider) == null;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      ref.read(selectedSecondaryCategoryProvider.notifier).clearSelection();
                      ref.read(selectedTertiaryCategoryProvider.notifier).clearSelection();
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? (isDark
                                ? MudayBrandTokens.champagne.withValues(alpha: 0.13)
                                : MudayBrandTokens.antiqueGold.withValues(alpha: 0.10))
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border(
                          bottom: BorderSide(
                            color: isSelected ? indicatorColor : Colors.transparent,
                            width: 1.6,
                          ),
                        ),
                      ),
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        style: AppDesignSystem.labelMedium.copyWith(
                          color: isSelected ? selectedColor : unselectedColor,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        ),
                        child: const Text('All', maxLines: 1),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          ...widget.categories.map((category) {
          final selectedSecondaryCategory =
              ref.watch(selectedSecondaryCategoryProvider);
          final isSelected = selectedSecondaryCategory?.toLowerCase() ==
              category.name.toLowerCase();

          return Padding(
            key: _itemKeys[category.name],
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  try {
                    ref
                        .read(selectedSecondaryCategoryProvider.notifier)
                        .selectSecondaryCategory(category.name);
                    ref
                        .read(selectedTertiaryCategoryProvider.notifier)
                        .clearSelection();
                  } catch (e, stack) {
                    LoggerService.logError(
                      'CatalogNavigation: Error selecting secondary category',
                      error: e,
                      stackTrace: stack,
                    );
                  }
                },
                borderRadius: BorderRadius.circular(10),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? (isDark
                            ? MudayBrandTokens.champagne.withValues(alpha: 0.13)
                            : MudayBrandTokens.antiqueGold.withValues(alpha: 0.10))
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    border: Border(
                      bottom: BorderSide(
                        color: isSelected
                            ? indicatorColor
                            : Colors.transparent,
                        width: 1.6,
                      ),
                    ),
                  ),
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    style: AppDesignSystem.labelMedium.copyWith(
                      color: isSelected ? selectedColor : unselectedColor,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    child: Text(
                      category.name,
                      maxLines: 1,
                      semanticsLabel: 'Secondary category ${category.name}',
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
        ],
      ),
    );
  }

  Widget _buildTertiaryCategories(BuildContext context, WidgetRef ref) {
    return ref
        .watch(currentTertiaryCategoriesProvider)
        .when(
          data: (tertiaryCategories) {
            if (tertiaryCategories.isEmpty) return const SizedBox.shrink();
            return Container(
              height: 28,
              margin: const EdgeInsets.only(top: 2, bottom: 1),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(), // Smoother scrolling
                itemCount: tertiaryCategories.length,
                itemBuilder: (context, index) {
                  final category = tertiaryCategories[index];
                  final selectedTertiaryCategory = ref.watch(
                    selectedTertiaryCategoryProvider,
                  );
                  final isSelected =
                      selectedTertiaryCategory?.toLowerCase() ==
                      category.name.toLowerCase();

                  return Padding(
                    padding: EdgeInsets.only(
                      left: index == 0 ? 16 : 6, // Reduced horizontal spacing
                      right: index == tertiaryCategories.length - 1 ? 16 : 6,
                    ),
                    child: _buildModernTertiaryChip(
                      context,
                      category,
                      isSelected,
                      () {
                        try {
                          ref
                              .read(selectedTertiaryCategoryProvider.notifier)
                              .selectTertiaryCategory(category.name);
                        } catch (e, stack) {
                          LoggerService.logError(
                            'CatalogNavigation: Error selecting tertiary category',
                            error: e,
                            stackTrace: stack,
                          );
                        }
                      },
                    ),
                  );
                },
              ),
            );
          },
          loading:
              () => Container(
                height: 28,
                margin: const EdgeInsets.only(top: 2, bottom: 1),
                child: const Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
          error: (error, stack) {
            LoggerService.logError(
              'CatalogNavigation: Error loading tertiary categories',
              error: error,
              stackTrace: stack,
            );
            return const SizedBox.shrink();
          },
        );
  }

  /// Builds a modern tertiary category chip
  Widget _buildModernTertiaryChip(
    BuildContext context,
    CatalogItem category,
    bool isSelected,
    VoidCallback onTap,
  ) {
    return FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      child: Builder(
        builder: (context) {
          final hasFocus = Focus.of(context).hasPrimaryFocus;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ), // Reduced padding for tighter spacing
                  decoration: BoxDecoration(
                    color:
                        isSelected
                            ? Colors.black.withValues(alpha: 0.08)
                            : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color:
                          isSelected
                              ? Colors.black.withValues(alpha: 0.15)
                              : (hasFocus
                                  ? Colors.black.withValues(alpha: 0.08)
                                  : Colors.transparent),
                      width: 1,
                    ),
                  ),
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                    style: TextStyle(
                      color:
                          isSelected
                              ? Colors.black
                              : Colors.black.withValues(alpha: 0.7),
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                      fontSize: 12,
                      letterSpacing: 0.2,
                      height: 1.3,
                    ),
                    child: Text(
                      category.name,
                      semanticsLabel: 'Tertiary category ${category.name}',
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
