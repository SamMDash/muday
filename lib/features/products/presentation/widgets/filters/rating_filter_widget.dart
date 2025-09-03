import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/products/presentation/providers/search_provider.dart';

class RatingFilterWidget extends ConsumerStatefulWidget {
  final Function(double) onRatingSelected;

  const RatingFilterWidget({required this.onRatingSelected, super.key});

  @override
  ConsumerState<RatingFilterWidget> createState() => _RatingFilterWidgetState();
}

class _RatingFilterWidgetState extends ConsumerState<RatingFilterWidget> {
  late double _selectedRating;

  @override
  void initState() {
    super.initState();
    final searchState = ref.read(searchProvider);
    _selectedRating = searchState.activeFilters.minRating ?? 0;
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
            'Rating',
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Show items with rating of:',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12.0),
              Row(
                children: [
                  Text('Any', style: theme.textTheme.bodySmall),
                  Expanded(
                    child: Slider(
                      value: _selectedRating,
                      min: 0,
                      max: 5,
                      divisions: 5,
                      activeColor: theme.colorScheme.primary,
                      inactiveColor: theme.colorScheme.primary.withAlpha(
                        (0.2 * 255).round(),
                      ),
                      label: _getLabelText(_selectedRating),
                      onChanged: (value) {
                        setState(() {
                          _selectedRating = value;
                        });
                      },
                      onChangeEnd: (value) {
                        widget.onRatingSelected(value);
                      },
                    ),
                  ),
                  Text(
                    '5★',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12.0),
              _buildRatingLabels(),
            ],
          ),
        ),
        const SizedBox(height: AppDesignSystem.spaceLG),
      ],
    );
  }

  String _getLabelText(double value) {
    if (value == 0) return 'Any';
    return '${value.toInt()}★ & Up';
  }

  Widget _buildRatingLabels() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(6, (index) {
        final isSelected = _selectedRating == index.toDouble();

        return GestureDetector(
          onTap: () {
            setState(() {
              _selectedRating = index.toDouble();
              widget.onRatingSelected(_selectedRating);
            });
          },
          child: Column(
            children: [
              _buildStars(index),
              Visibility(
                visible: isSelected,
                child: Container(
                  margin: const EdgeInsets.only(top: 4),
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildStars(int rating) {
    if (rating == 0) {
      return Text(
        'Any',
        style: TextStyle(
          fontSize: 12,
          fontWeight:
              _selectedRating == 0 ? FontWeight.bold : FontWeight.normal,
          color:
              _selectedRating == 0
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.onSurface,
        ),
      );
    }

    return Row(
      children: List.generate(5, (starIndex) {
        return Icon(
          starIndex < rating ? Icons.star : Icons.star_border,
          size: 16,
          color:
              _selectedRating == rating
                  ? Theme.of(context).colorScheme.primary
                  : starIndex < rating
                  ? Colors.amber
                  : Colors.grey,
        );
      }),
    );
  }
}
