import 'package:flutter/material.dart';

class SectionBar extends StatelessWidget {
  final List<String> categories;
  final String selectedCategory;
  final void Function(String)? onCategorySelected;
  final TextStyle? style; // Added optional style parameter

  const SectionBar({
    required this.categories,
    required this.selectedCategory,
    this.onCategorySelected,
    this.style, // Initialize the style parameter
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.only(bottom: 5),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: theme.dividerColor, width: 1),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: categories.map((category) {
          final isSelected = category == selectedCategory;
          return TextButton(
            onPressed: () => onCategorySelected?.call(category),
            child: Text(
              category,
              style: style?.copyWith( // Apply the custom style if provided
                    color: isSelected ? theme.primaryColor : theme.textTheme.bodyLarge?.color,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ) ?? TextStyle(
                    color: isSelected ? theme.primaryColor : theme.textTheme.bodyLarge?.color,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 12,
                  ),
            ),
          );
        }).toList(),
      ),
    );
  }
}