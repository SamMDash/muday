import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../shared/models/navigation_model.dart';
import '../../../../../shared/providers/navigation_providers.dart';
import '../../../../../shared/services/logger_service.dart';

/// CatalogNavigation displays hierarchical category navigation for products.
/// Uses LoggerService for error handling.
class CatalogNavigation extends ConsumerWidget {
  final List<CatalogItem> categories;
  final bool showTertiaryCategories;

  const CatalogNavigation({
    super.key,
    required this.categories,
    this.showTertiaryCategories = true,
  });
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedSecondaryCategory = ref.watch(
      selectedSecondaryCategoryProvider,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Secondary Categories (Current Implementation)
        _buildSecondaryCategories(context, ref),

        // Tertiary Categories
        if (showTertiaryCategories && selectedSecondaryCategory != null)
          _buildTertiaryCategories(context, ref),
      ],
    );
  }

  Widget _buildSecondaryCategories(BuildContext context, WidgetRef ref) {
    return Container(
      height: 48, // Increased height for better touch targets
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
        ), // Increased padding
        physics: const BouncingScrollPhysics(), // Smoother scrolling
        child: Row(
          children:
              categories.asMap().entries.map((entry) {
                final category = entry.value;
                final selectedSecondaryCategory = ref.watch(
                  selectedSecondaryCategoryProvider,
                );
                final isSelected =
                    selectedSecondaryCategory?.toLowerCase() ==
                    category.name.toLowerCase();

                return Padding(
                  padding: const EdgeInsets.only(
                    right: 12,
                  ), // Reduced gap for better density
                  child: _buildModernCategoryChip(
                    context,
                    category,
                    isSelected,
                    () {
                      try {
                        ref
                            .read(selectedSecondaryCategoryProvider.notifier)
                            .selectSecondaryCategory(category.name);
                        // Clear tertiary selection when secondary changes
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
                  ),
                );
              }).toList(),
        ),
      ),
    );
  }

  /// Builds a modern category chip with improved styling
  Widget _buildModernCategoryChip(
    BuildContext context,
    CatalogItem category,
    bool isSelected,
    VoidCallback onTap,
  ) {
    return FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      autofocus: false,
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
                borderRadius: BorderRadius.circular(24), // More rounded
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ), // Better padding
                  decoration: BoxDecoration(
                    color:
                        isSelected
                            ? Colors.black.withValues(alpha: 0.05)
                            : Colors.transparent,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color:
                          isSelected
                              ? Colors.black.withValues(alpha: 0.2)
                              : (hasFocus
                                  ? Colors.black.withValues(alpha: 0.1)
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
                              : (hasFocus
                                  ? Colors.black.withValues(alpha: 0.8)
                                  : Colors.black.withValues(alpha: 0.6)),
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                      fontSize: 14, // Slightly larger
                      letterSpacing: 0.25, // Better letter spacing
                      height: 1.2, // Better line height
                    ),
                    child: Text(
                      category.name,
                      semanticsLabel: 'Secondary category ${category.name}',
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

  Widget _buildTertiaryCategories(BuildContext context, WidgetRef ref) {
    return ref
        .watch(currentTertiaryCategoriesProvider)
        .when(
          data: (tertiaryCategories) {
            if (tertiaryCategories.isEmpty) return const SizedBox.shrink();
            return Container(
              height: 44, // Increased height for better touch targets
              margin: const EdgeInsets.only(top: 12, bottom: 4),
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
                      left: index == 0 ? 20 : 8, // Consistent with secondary
                      right: index == tertiaryCategories.length - 1 ? 20 : 8,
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
                height: 44,
                margin: const EdgeInsets.only(top: 12, bottom: 4),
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
                    horizontal: 12,
                    vertical: 8,
                  ),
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
