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
    return SizedBox(
      height: 40,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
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
                  padding: const EdgeInsets.only(right: 16),
                  child: FocusableActionDetector(
                    mouseCursor: SystemMouseCursors.click,
                    autofocus: false,
                    child: Builder(
                      builder: (context) {
                        final hasFocus = Focus.of(context).hasPrimaryFocus;
                        return InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () {
                            try {
                              ref
                                  .read(
                                    selectedSecondaryCategoryProvider.notifier,
                                  )
                                  .selectSecondaryCategory(category.name);
                              // Clear tertiary selection when secondary changes
                              ref
                                  .read(
                                    selectedTertiaryCategoryProvider.notifier,
                                  )
                                  .clearSelection();
                            } catch (e, stack) {
                              LoggerService.logError(
                                'CatalogNavigation: Error selecting secondary category',
                                error: e,
                                stackTrace: stack,
                              );
                            }
                          },
                          onFocusChange: (focused) {
                            // rebuild to show focus state via Ink decoration
                            (context as Element).markNeedsBuild();
                          },
                          child: Ink(
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color:
                                      isSelected
                                          ? Colors.black
                                          : Colors.transparent,
                                  width: 2,
                                ),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8,
                                horizontal: 2,
                              ),
                              child: Semantics(
                                button: true,
                                selected: isSelected,
                                label: 'Secondary category ${category.name}',
                                child: Text(
                                  category.name,
                                  style: TextStyle(
                                    color:
                                        isSelected
                                            ? Colors.black
                                            : (hasFocus
                                                ? Colors.black
                                                : Colors.grey.shade600),
                                    fontWeight:
                                        isSelected
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                    fontSize: 13,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                );
              }).toList(),
        ),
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
              height: 35,
              margin: const EdgeInsets.only(top: 8),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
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
                      left: index == 0 ? 16 : 6,
                      right: index == tertiaryCategories.length - 1 ? 16 : 6,
                    ),
                    child: FocusableActionDetector(
                      mouseCursor: SystemMouseCursors.click,
                      child: Builder(
                        builder: (context) {
                          final hasFocus = Focus.of(context).hasPrimaryFocus;
                          return GestureDetector(
                            onTap: () {
                              try {
                                ref
                                    .read(
                                      selectedTertiaryCategoryProvider.notifier,
                                    )
                                    .selectTertiaryCategory(category.name);
                              } catch (e, stack) {
                                LoggerService.logError(
                                  'CatalogNavigation: Error selecting tertiary category',
                                  error: e,
                                  stackTrace: stack,
                                );
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    isSelected
                                        ? Colors.grey.shade200
                                        : Colors.transparent,
                                borderRadius: BorderRadius.circular(15),
                                border:
                                    hasFocus && !isSelected
                                        ? Border.all(
                                          color: Colors.black.withValues(
                                            alpha: 0.06,
                                          ),
                                        )
                                        : null,
                              ),
                              child: Semantics(
                                button: true,
                                selected: isSelected,
                                label: 'Tertiary category ${category.name}',
                                child: Text(
                                  category.name,
                                  style: TextStyle(
                                    color:
                                        isSelected
                                            ? Colors.black
                                            : Colors.grey.shade500,
                                    fontWeight: FontWeight.w400,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
            );
          },
          loading:
              () => const SizedBox(
                height: 35,
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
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
}
