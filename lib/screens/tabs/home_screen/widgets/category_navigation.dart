import 'package:flutter/material.dart';
import 'package:zemen/utils/responsive_layout.dart';

class CategoryNavigation extends StatelessWidget {
  final List<Map<String, dynamic>> categories;
  final Function(int) onCategorySelected;
  final bool isSticky;
  
  const CategoryNavigation({
    super.key,
    required this.categories,
    required this.onCategorySelected,
    this.isSticky = false,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = context.isMobile;
    final isDesktop = context.isDesktop;
    
    return Container(
      height: isMobile ? 48 : 56,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha((0.05 * 255).toInt()),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: isDesktop ? 1200 : double.infinity,
          ),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final category = categories[index];
              final isSelected = category['isSelected'];
              
              return GestureDetector(
                onTap: () => onCategorySelected(index),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isMobile ? 16 : 24
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: isSelected ? Colors.black : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                  child: Text(
                    category['name'],
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      fontSize: context.responsiveFontSize(13),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}