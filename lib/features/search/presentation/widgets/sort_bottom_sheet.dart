import 'package:flutter/material.dart';
import '../../../../core/design/app_design_system.dart';
import '../../services/search_service.dart';

/// Bottom sheet for selecting sort options
class SortBottomSheet extends StatelessWidget {
  final SortOption currentSort;
  final Function(SortOption) onSortChanged;

  const SortBottomSheet({
    super.key,
    required this.currentSort,
    required this.onSortChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDesignSystem.space4),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Container(
            padding: EdgeInsets.all(AppDesignSystem.spaceMD),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppDesignSystem.outline),
              ),
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
                Expanded(
                  child: Text(
                    'Sort By',
                    style: AppDesignSystem.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(width: 48), // Balance the close button
              ],
            ),
          ),

          // Sort options
          Padding(
            padding: EdgeInsets.symmetric(vertical: AppDesignSystem.spaceSM),
            child: Column(
              children: [
                _buildSortOption(
                  SortOption.relevance,
                  'Relevance',
                  'Best match for your search',
                  Icons.star_outline,
                ),
                _buildSortOption(
                  SortOption.priceLowToHigh,
                  'Price: Low to High',
                  'Lowest price first',
                  Icons.arrow_upward,
                ),
                _buildSortOption(
                  SortOption.priceHighToLow,
                  'Price: High to Low',
                  'Highest price first',
                  Icons.arrow_downward,
                ),
                _buildSortOption(
                  SortOption.newest,
                  'Newest First',
                  'Recently added products',
                  Icons.schedule,
                ),
                _buildSortOption(
                  SortOption.rating,
                  'Highest Rated',
                  'Best customer reviews',
                  Icons.star,
                ),
                _buildSortOption(
                  SortOption.popularity,
                  'Most Popular',
                  'Trending products',
                  Icons.trending_up,
                ),
                _buildSortOption(
                  SortOption.nameAZ,
                  'Name: A to Z',
                  'Alphabetical order',
                  Icons.sort_by_alpha,
                ),
                _buildSortOption(
                  SortOption.nameZA,
                  'Name: Z to A',
                  'Reverse alphabetical',
                  Icons.sort_by_alpha,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSortOption(
    SortOption option,
    String title,
    String subtitle,
    IconData icon,
  ) {
    final isSelected = currentSort == option;

    return Builder(
      builder:
          (context) => ListTile(
            leading: Icon(
              icon,
              color:
                  isSelected
                      ? AppDesignSystem.primary
                      : AppDesignSystem.onSurfaceVariant,
            ),
            title: Text(
              title,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                color:
                    isSelected
                        ? AppDesignSystem.primary
                        : AppDesignSystem.onSurface,
              ),
            ),
            subtitle: Text(
              subtitle,
              style: TextStyle(color: AppDesignSystem.onSurfaceVariant),
            ),
            trailing:
                isSelected
                    ? Icon(Icons.check_circle, color: AppDesignSystem.primary)
                    : null,
            onTap: () {
              onSortChanged(option);
              Navigator.pop(context);
            },
          ),
    );
  }
}
