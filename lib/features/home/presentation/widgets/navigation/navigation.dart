import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../shared/models/navigation_model.dart';
import '../../../../../shared/providers/navigation_providers.dart';

class CatalogNavigation extends ConsumerWidget {
  final List<CatalogItem> categories;
  
  const CatalogNavigation({
    super.key,
    required this.categories,
  });
  
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      height: 40,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),        child: Row(
          children: categories.asMap().entries.map((entry) {
            final category = entry.value;
            return Padding(
              padding: const EdgeInsets.only(right: 16),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),                onTap: () {
                  ref.read(selectedSecondaryCategoryProvider.notifier).selectSecondaryCategory(category.name);
                },
                child: Ink(
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: category.isSelected ? Colors.black : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                    child: Text(
                      category.name,
                      style: TextStyle(
                        color: category.isSelected ? Colors.black : Colors.grey.shade600,
                        fontWeight: category.isSelected ? FontWeight.w600 : FontWeight.w400,
                        fontSize: 13,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
