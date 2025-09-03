import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';

class ToggleFilterOption {
  final String id;
  final String label;
  final IconData icon;
  final String description;

  const ToggleFilterOption({
    required this.id,
    required this.label,
    required this.icon,
    required this.description,
  });
}

class ToggleFiltersWidget extends StatelessWidget {
  final List<ToggleFilterOption> options;
  final Map<String, bool> currentValues;
  final Function(String, bool) onToggleChanged;

  const ToggleFiltersWidget({
    required this.options,
    required this.currentValues,
    required this.onToggleChanged,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(
            AppDesignSystem.spaceMD,
          ).copyWith(bottom: 8),
          child: Text(
            'Quick Filters',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: options.length,
          itemBuilder: (context, index) {
            final option = options[index];
            final isActive = currentValues[option.id] ?? false;

            return SwitchListTile(
              title: Text(
                option.label,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              subtitle: Text(
                option.description,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              secondary: Icon(
                option.icon,
                color:
                    isActive
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
              ),
              value: isActive,
              onChanged: (value) => onToggleChanged(option.id, value),
              activeThumbColor: theme.colorScheme.primary,
              contentPadding: const EdgeInsets.all(
                AppDesignSystem.spaceMD,
              ).copyWith(top: 4, bottom: 4),
            );
          },
        ),
        const Divider(height: 32, thickness: 1),
      ],
    );
  }
}

class QuickFilterChips extends StatelessWidget {
  final List<ToggleFilterOption> options;
  final Map<String, bool> currentValues;
  final Function(String, bool) onToggleChanged;

  const QuickFilterChips({
    required this.options,
    required this.currentValues,
    required this.onToggleChanged,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children:
            options.map((option) {
              final isActive = currentValues[option.id] ?? false;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        option.icon,
                        size: 16,
                        color:
                            isActive
                                ? Colors.white
                                : Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(option.label),
                    ],
                  ),
                  selected: isActive,
                  onSelected:
                      (selected) => onToggleChanged(option.id, selected),
                  elevation: 0,
                  pressElevation: 0,
                  backgroundColor: Colors.transparent,
                  selectedColor: Theme.of(context).colorScheme.primary,
                  labelStyle: TextStyle(
                    color:
                        isActive
                            ? Colors.white
                            : Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w500,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.primary,
                      width: 1,
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              );
            }).toList(),
      ),
    );
  }
}
