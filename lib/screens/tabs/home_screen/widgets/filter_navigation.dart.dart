import 'package:flutter/material.dart';
import 'package:zemen/utils/responsive_layout.dart';

class QuickFilterNavigation extends StatelessWidget {
  final List<Map<String, dynamic>> quickFilters;
  final Function(int) onFilterSelected;

  const QuickFilterNavigation({
    Key? key,
    required this.quickFilters,
    required this.onFilterSelected,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: quickFilters.map((filter) {
          final index = quickFilters.indexOf(filter);
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0), // Increased spacing between items
            child: GestureDetector(
              onTap: () => onFilterSelected(index),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start, // Left-align the text
                children: [
                  Text(
                    filter['name'],
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: filter['isSelected'] ? FontWeight.bold : FontWeight.normal,
                      color: filter['isSelected'] ? Colors.black : Colors.grey,
                    ),
                  ),
                  if (filter['isSelected'])
                    Container(
                      margin: const EdgeInsets.only(top: 4.0),
                      height: 2,
                      width: 20,
                      color: Colors.black,
                    ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class QuickFilters extends StatelessWidget {
  final List<Map<String, dynamic>> filters;
  final Function(int) onFilterSelected;

  const QuickFilters({
    super.key,
    required this.filters,
    required this.onFilterSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = context.isMobile;
    final isDesktop = context.isDesktop;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: isDesktop ? 1200 : double.infinity,
      ),
      child: Center(
        child: Container(
          width: double.infinity,
          height: isMobile ? 50 : 60,
          padding: EdgeInsets.symmetric(horizontal: isMobile ? 12.0 : 20.0), // Further reduced spacing for better compactness
          margin: const EdgeInsets.only(bottom: 16),
          child: QuickFilterNavigation(
            quickFilters: filters,
            onFilterSelected: onFilterSelected,
          ),
        ),
      ),
    );
  }
}