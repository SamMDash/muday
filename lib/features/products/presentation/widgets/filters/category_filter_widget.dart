import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/products/presentation/providers/search_provider.dart';

class CategoryFilterWidget extends ConsumerStatefulWidget {
  final List<String> categories;
  final Function(List<String>) onCategoriesSelected;

  const CategoryFilterWidget({
    required this.categories,
    required this.onCategoriesSelected,
    super.key,
  });

  @override
  ConsumerState<CategoryFilterWidget> createState() =>
      _CategoryFilterWidgetState();
}

class _CategoryFilterWidgetState extends ConsumerState<CategoryFilterWidget> {
  late List<String> _selectedCategories;

  @override
  void initState() {
    super.initState();
    final searchState = ref.read(searchProvider);
    _selectedCategories = searchState.activeFilters.categoryIds ?? [];
  }

  void _toggleCategory(String category) {
    setState(() {
      if (_selectedCategories.contains(category)) {
        _selectedCategories.remove(category);
      } else {
        _selectedCategories.add(category);
      }
      widget.onCategoriesSelected(_selectedCategories);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDesignSystem.spaceMD,
          ).copyWith(top: 16, bottom: 8),
          child: Text(
            'Categories',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: widget.categories.length,
          itemBuilder: (context, index) {
            final category = widget.categories[index];
            final isSelected = _selectedCategories.contains(category);

            return CheckboxListTile(
              title: Text(
                category,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
              value: isSelected,
              onChanged: (_) => _toggleCategory(category),
              activeColor: theme.colorScheme.primary,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppDesignSystem.spaceMD,
              ).copyWith(top: 4, bottom: 4),
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
            );
          },
        ),
        const Divider(height: 32, thickness: 1),
      ],
    );
  }
}
