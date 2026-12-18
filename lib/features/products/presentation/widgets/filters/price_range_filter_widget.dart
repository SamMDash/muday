import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/products/presentation/providers/search_provider.dart';

class PriceRangeFilterWidget extends ConsumerStatefulWidget {
  final double minPrice;
  final double maxPrice;
  final Function(RangeValues) onRangeSelected;

  const PriceRangeFilterWidget({
    required this.minPrice,
    required this.maxPrice,
    required this.onRangeSelected,
    super.key,
  });

  @override
  ConsumerState<PriceRangeFilterWidget> createState() =>
      _PriceRangeFilterWidgetState();
}

class _PriceRangeFilterWidgetState
    extends ConsumerState<PriceRangeFilterWidget> {
  late RangeValues _currentRangeValues;

  @override
  void initState() {
    super.initState();
    final searchState = ref.read(searchProvider);

    if (searchState.activeFilters.priceRange != null) {
      _currentRangeValues = searchState.activeFilters.priceRange!;
    } else {
      _currentRangeValues = RangeValues(widget.minPrice, widget.maxPrice);
    }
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
            'Price Range',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDesignSystem.spaceMD,
          ),
          child: Column(
            children: [
              RangeSlider(
                values: _currentRangeValues,
                min: widget.minPrice,
                max: widget.maxPrice,
                divisions: ((widget.maxPrice - widget.minPrice) / 10).ceil(),
                labels: RangeLabels(
                  '\$${_currentRangeValues.start.round()}',
                  '\$${_currentRangeValues.end.round()}',
                ),
                onChanged: (RangeValues values) {
                  setState(() {
                    _currentRangeValues = values;
                  });
                },
                onChangeEnd: (RangeValues values) {
                  widget.onRangeSelected(values);
                },
                activeColor: theme.colorScheme.primary,
                inactiveColor: theme.colorScheme.primary.withAlpha(
                  (0.2 * 255).round(),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '\$${_currentRangeValues.start.round()}',
                    style: theme.textTheme.bodyMedium,
                  ),
                  Text(
                    '\$${_currentRangeValues.end.round()}',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 32, thickness: 1),
      ],
    );
  }
}
