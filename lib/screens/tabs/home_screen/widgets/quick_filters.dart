import 'package:flutter/material.dart';
import 'package:zemen/utils/responsive_layout.dart';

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
          height: isMobile ? 50 : 60,
          padding: EdgeInsets.symmetric(
            horizontal: ResponsiveLayout.getHorizontalPadding(context).left, 
            vertical: isMobile ? 8 : 10
          ),
          margin: const EdgeInsets.only(bottom: 16),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: filters.length,
            itemBuilder: (context, index) {
              final filter = filters[index];
              final isSelected = filter['isSelected'];
              
              return GestureDetector(
                onTap: () => onFilterSelected(index),
                child: Container(
                  margin: EdgeInsets.symmetric(
                    horizontal: isMobile ? 6 : 8
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: isMobile ? 20 : 24
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.black : Colors.white,
                    border: Border.all(color: Colors.black),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    filter['name'],
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.black,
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