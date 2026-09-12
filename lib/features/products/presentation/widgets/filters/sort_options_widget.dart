import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/products/presentation/providers/search_provider.dart';

class SortOption {
  final String id;
  final String label;
  final String? description;
  final IconData icon;

  const SortOption({
    required this.id,
    required this.label,
    this.description,
    required this.icon,
  });
}

class SortOptionsWidget extends ConsumerWidget {
  final Function(String) onSortOptionSelected;
  final bool showAsPopup;

  static const List<SortOption> sortOptions = [
    SortOption(
      id: 'popularity',
      label: 'Most Popular',
      description: 'Sort by number of reviews and ratings',
      icon: Icons.trending_up,
    ),
    SortOption(
      id: 'price_asc',
      label: 'Price: Low to High',
      description: 'Sort from lowest to highest price',
      icon: Icons.arrow_upward,
    ),
    SortOption(
      id: 'price_desc',
      label: 'Price: High to Low',
      description: 'Sort from highest to lowest price',
      icon: Icons.arrow_downward,
    ),
    SortOption(
      id: 'newest',
      label: 'Newest First',
      description: 'Sort by most recently added',
      icon: Icons.schedule,
    ),
    SortOption(
      id: 'rating',
      label: 'Highest Rated',
      description: 'Sort by highest customer ratings',
      icon: Icons.star,
    ),
    SortOption(
      id: 'name_asc',
      label: 'Name: A to Z',
      description: 'Sort alphabetically',
      icon: Icons.sort_by_alpha,
    ),
    SortOption(
      id: 'name_desc',
      label: 'Name: Z to A',
      description: 'Sort alphabetically in reverse',
      icon: Icons.sort_by_alpha,
    ),
    SortOption(
      id: 'discount',
      label: 'Biggest Discount',
      description: 'Sort by highest discount percentage',
      icon: Icons.local_offer,
    ),
  ];

  const SortOptionsWidget({
    required this.onSortOptionSelected,
    this.showAsPopup = false,
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final searchState = ref.watch(searchProvider);
    final currentSortOption = searchState.activeFilters.sortBy ?? 'popularity';

    // Find the current sort option for display
    final currentOption = sortOptions.firstWhere(
      (option) => option.id == currentSortOption,
      orElse: () => sortOptions[0],
    );

    if (showAsPopup) {
      return _buildSortPopupMenu(context, theme, currentOption);
    }

    return _buildSortSelector(context, theme, currentSortOption);
  }

  Widget _buildSortPopupMenu(
    BuildContext context,
    ThemeData theme,
    SortOption currentOption,
  ) {
    return PopupMenuButton<String>(
      tooltip: 'Sort products',
      initialValue: currentOption.id,
      onSelected: onSortOptionSelected,
      itemBuilder:
          (context) =>
              sortOptions.map((option) {
                return PopupMenuItem<String>(
                  value: option.id,
                  child: Row(
                    children: [
                      Icon(
                        option.icon,
                        size: 18,
                        color:
                            option.id == currentOption.id
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurface,
                      ),
                      const SizedBox(width: 12.0),
                      Text(
                        option.label,
                        style: TextStyle(
                          fontWeight:
                              option.id == currentOption.id
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                          color:
                              option.id == currentOption.id
                                  ? theme.colorScheme.primary
                                  : null,
                        ),
                      ),
                      if (option.id == currentOption.id)
                        Padding(
                          padding: const EdgeInsets.only(left: 8.0),
                          child: Icon(
                            Icons.check,
                            size: 16,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                    ],
                  ),
                );
              }).toList(),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Sort: ${currentOption.label}',
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w500,
              fontSize: 13,
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            Icons.arrow_drop_down,
            color: theme.colorScheme.onSurface,
            size: 18,
          ),
        ],
      ),
    );
  }

  Widget _buildSortSelector(
    BuildContext context,
    ThemeData theme,
    String currentSortOption,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
          child: Text(
            'Sort By',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: sortOptions.length,
          itemBuilder: (context, index) {
            final option = sortOptions[index];
            final isSelected = option.id == currentSortOption;

            return ListTile(
              title: Text(
                option.label,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
              subtitle:
                  option.description != null
                      ? Text(
                        option.description!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      )
                      : null,
              leading: Icon(
                option.icon,
                color: isSelected ? theme.colorScheme.primary : null,
              ),
              trailing: InkWell(
                onTap: () => onSortOptionSelected(option.id),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    isSelected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color:
                        isSelected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurface.withValues(
                              alpha: 0.6,
                            ),
                  ),
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppDesignSystem.spaceMD,
              ),
              dense: true,
              onTap: () => onSortOptionSelected(option.id),
            );
          },
        ),
        const Divider(height: 32, thickness: 1),
      ],
    );
  }
}
