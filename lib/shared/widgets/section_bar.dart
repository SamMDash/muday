import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';

class SectionBar extends StatelessWidget {
  final List<String> categories;
  final String selectedCategory;
  final ValueChanged<String> onCategorySelected;

  const SectionBar({
    required this.categories,
    required this.selectedCategory,
    required this.onCategorySelected,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      height: 60,
      margin: const EdgeInsets.symmetric(vertical: 16),
      child: Stack(
        children: [
          // Horizontal scrolling categories
          ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final category = categories[index];
              final isSelected = selectedCategory == category;

              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                decoration: BoxDecoration(
                  color:
                      isSelected
                          ? theme.colorScheme.primary
                          : isDark
                          ? Colors.grey[800]
                          : Colors.grey[200],
                  borderRadius: BorderRadius.circular(30),
                  boxShadow:
                      isSelected
                          ? [
                            BoxShadow(
                              color: theme.colorScheme.primary.withAlpha(
                                (0.4 * 255).toInt(),
                              ),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
                          : null,
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(30),
                    onTap: () => onCategorySelected(category),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _getCategoryIcon(category),
                            color:
                                isSelected
                                    ? Colors.white
                                    : theme.colorScheme.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            category,
                            style: isSelected
                                ? AppDesignSystem.titleLarge.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 24,
                                  )
                                : AppDesignSystem.titleMedium.copyWith(
                                    color: isDark
                                        ? Colors.white
                                        : Colors.grey[800],
                                    fontWeight: FontWeight.w700,
                                    fontSize: 20,
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),

          // Gradient shadows for scrolling indication
          if (categories.length > 3) ...[
            // Left shadow
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 40,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerRight,
                    end: Alignment.centerLeft,
                    colors: [
                      isDark
                          ? AppDesignSystem.background.withValues(alpha: 0.0)
                          : AppDesignSystem.surface.withValues(alpha: 0.0),
                      isDark
                          ? AppDesignSystem.background
                          : AppDesignSystem.surface,
                    ],
                  ),
                ),
              ),
            ),

            // Right shadow
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: 40,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      isDark
                          ? AppDesignSystem.background.withValues(alpha: 0.0)
                          : AppDesignSystem.surface.withValues(alpha: 0.0),
                      isDark
                          ? AppDesignSystem.background
                          : AppDesignSystem.surface,
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Habesha Kemis':
        return Icons.woman;
      case 'Chiffon':
        return Icons.man;
      case 'Leather':
        return Icons.child_care;
      case 'Jewellery':
        return Icons.watch;
      case 'Others':
        return Icons.more_horiz;
      default:
        return Icons.all_inclusive;
    }
  }
}
