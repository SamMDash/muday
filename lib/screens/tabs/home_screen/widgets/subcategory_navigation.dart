import 'package:flutter/material.dart';
import 'package:zemen/utils/responsive_layout.dart';

class SubcategoryNavigation extends StatelessWidget {
  final List<Map<String, dynamic>> subcategories;
  final Function(int) onSubcategorySelected;
  
  const SubcategoryNavigation({
    super.key,
    required this.subcategories,
    required this.onSubcategorySelected,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = context.isMobile;
    final isDesktop = context.isDesktop;
    
    return Container(
      height: isMobile ? 40 : 48,
      decoration: const BoxDecoration(
        color: Colors.white,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: isDesktop ? 1200 : double.infinity,
          ),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: subcategories.length,
            itemBuilder: (context, index) {
              final category = subcategories[index];
              final isSelected = category['isSelected'];
              
              return GestureDetector(
                onTap: () => onSubcategorySelected(index),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isMobile ? 16 : 24
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    category['name'],
                    style: TextStyle(
                      color: isSelected ? Colors.black : Colors.grey.shade600,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      fontSize: context.responsiveFontSize(12),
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