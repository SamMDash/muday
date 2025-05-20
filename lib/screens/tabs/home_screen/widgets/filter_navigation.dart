import 'package:flutter/material.dart';

class QuickFilterNavigation extends StatelessWidget {
  final List<Map<String, dynamic>> quickFilters;
  final Function(int) onFilterSelected;
  final double height;
  final bool usePills;
  final EdgeInsets padding;

  const QuickFilterNavigation({
    super.key,
    required this.quickFilters,
    required this.onFilterSelected,
    this.height = 40,
    this.usePills = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 16.0),
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 360;
    
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: quickFilters.asMap().entries.map((entry) {
          final index = entry.key;
          final filter = entry.value;
          final isSelected = filter['isSelected'] ?? false;
          
          // Calculate dynamic spacing based on screen size
          final horizontalSpacing = isSmallScreen ? 12.0 : 16.0;
          
          return Padding(
            padding: EdgeInsets.only(
              right: horizontalSpacing,
              left: index == 0 ? 0 : horizontalSpacing,
            ),
            child: usePills 
                ? _buildPillFilter(context, filter, isSelected, index)
                : _buildUnderlinedFilter(context, filter, isSelected, index),
          );
        }).toList(),
      ),
    );
  }
  
  Widget _buildPillFilter(BuildContext context, Map<String, dynamic> filter, bool isSelected, int index) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onFilterSelected(index),
        borderRadius: BorderRadius.circular(20),
        splashColor: Theme.of(context).primaryColor.withOpacity(0.1),
        highlightColor: Theme.of(context).primaryColor.withOpacity(0.05),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected 
                ? Theme.of(context).primaryColor.withOpacity(0.1)
                : Colors.transparent,
            border: Border.all(
              color: isSelected 
                  ? Theme.of(context).primaryColor
                  : Colors.grey.withOpacity(0.3),
              width: 1.0,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            filter['name'],
            style: TextStyle(
              fontSize: 14,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              color: isSelected ? Theme.of(context).primaryColor : Colors.grey.shade700,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ),
    );
  }
  
  Widget _buildUnderlinedFilter(BuildContext context, Map<String, dynamic> filter, bool isSelected, int index) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onFilterSelected(index),
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                filter['name'],
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  color: isSelected ? Colors.black : Colors.grey.shade600,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 4),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 2,
                width: isSelected ? 24 : 0,
                decoration: BoxDecoration(
                  color: isSelected ? Colors.black : Colors.transparent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class QuickFilters extends StatelessWidget {
  final List<Map<String, dynamic>> filters;
  final Function(int) onFilterSelected;
  final bool usePills;
  final Color backgroundColor;
  final bool useElevation;

  const QuickFilters({
    super.key,
    required this.filters,
    required this.onFilterSelected,
    this.usePills = true,
    this.backgroundColor = Colors.white,
    this.useElevation = false,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth <= 768;
    final isTablet = screenWidth > 768 && screenWidth <= 1024;
    final isDesktop = screenWidth > 1024;
    
    // Dynamic container sizing
    final height = isMobile ? 48.0 : isTablet ? 56.0 : 60.0;
    final horizontalPadding = isMobile ? 8.0 : isTablet ? 16.0 : 24.0;
    
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: backgroundColor,
        boxShadow: useElevation ? [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ] : null,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: isDesktop ? 1200 : double.infinity,
          ),
          child: Container(
            height: height,
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: QuickFilterNavigation(
              quickFilters: filters,
              onFilterSelected: onFilterSelected,
              usePills: usePills,
              height: height - 16,
              padding: EdgeInsets.zero,
            ),
          ),
        ),
      ),
    );
  }
}