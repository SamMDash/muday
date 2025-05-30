import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../domain/models/category_model.dart';

class QuickFilters extends StatefulWidget {
  final List<dynamic> filters;
  final Function(int) onFilterSelected;
  final bool usePills;
  final Color backgroundColor;
  final bool useElevation;
  final Color? activeColor;
  final Color? inactiveColor;
  final double? height;         // Added parameter for custom height
  final double? fontSize;       // Added parameter for custom font size
  final EdgeInsets? pillPadding; // Added parameter for custom pill padding
  final Alignment alignment;    // Added parameter for custom alignment

  const QuickFilters({
    super.key,
    required this.filters,
    required this.onFilterSelected,
    this.usePills = true,
    this.backgroundColor = Colors.white,
    this.useElevation = false,
    this.activeColor,
    this.inactiveColor,
    this.height,            // Added parameter
    this.fontSize,          // Added parameter
    this.pillPadding,       // Added parameter
    this.alignment = Alignment.center, // Default center alignment
  });
  
  @override
  State<QuickFilters> createState() => _QuickFiltersState();
}

class _QuickFiltersState extends State<QuickFilters> with SingleTickerProviderStateMixin {
  late ScrollController _scrollController;
  int _hoveredIndex = -1;
  double _scrollPosition = 0.0;
  bool _showLeftArrow = false;
  bool _showRightArrow = true;
  late AnimationController _bounceController;
  late Animation<double> _bounceAnimation;
  
  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_updateScrollArrows);
    
    _bounceController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    
    _bounceAnimation = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -3.0), weight: 1.0),
      TweenSequenceItem(tween: Tween(begin: -3.0, end: 3.0), weight: 1.0),
      TweenSequenceItem(tween: Tween(begin: 3.0, end: 0.0), weight: 1.0),
    ]).animate(CurvedAnimation(
      parent: _bounceController,
      curve: Curves.easeInOut,
    ));
  }
  
  @override
  void dispose() {
    _scrollController.removeListener(_updateScrollArrows);
    _scrollController.dispose();
    _bounceController.dispose();
    super.dispose();
  }
  
  void _updateScrollArrows() {
    setState(() {
      _scrollPosition = _scrollController.position.pixels;
      _showLeftArrow = _scrollPosition > 10;
      _showRightArrow = _scrollController.position.maxScrollExtent - _scrollPosition > 10;
    });
  }
  
  void _scrollTo(bool scrollLeft) {
    final screenWidth = MediaQuery.of(context).size.width;
    final scrollAmount = screenWidth * 0.3;
    
    if (scrollLeft) {
      final newPosition = (_scrollPosition - scrollAmount).clamp(
        0.0, 
        _scrollController.position.maxScrollExtent
      );
      _scrollController.animateTo(
        newPosition,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
      );
    } else {
      final newPosition = (_scrollPosition + scrollAmount).clamp(
        0.0, 
        _scrollController.position.maxScrollExtent
      );
      _scrollController.animateTo(
        newPosition,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
      );
    }
    
    _bounceController.reset();
    _bounceController.forward();
  }
  
  // Play haptic feedback on filter selection
  void _onFilterTap(int index) {
    HapticFeedback.lightImpact();
    widget.onFilterSelected(index);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth <= 768;
    final isTablet = screenWidth > 768 && screenWidth <= 1024;
    final isDesktop = screenWidth > 1024;
    
    // Dynamic container sizing
    final height = widget.height ?? (isMobile ? 50.0 : isTablet ? 60.0 : 64.0);
    final horizontalPadding = isMobile ? 8.0 : isTablet ? 16.0 : 24.0;
    
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: widget.backgroundColor,
        boxShadow: widget.useElevation ? [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ] : null,
      ),      child: Align(
        alignment: widget.alignment, // Use the alignment property
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: isDesktop ? 1200 : double.infinity,
          ),
          child: Container(
            height: height,
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: Stack(
              children: [
                _buildFilterNavigation(context, height),
                
                // Left arrow for scrolling
                if (!isMobile && _showLeftArrow)
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    child: _buildScrollArrow(true),
                  ),
                
                // Right arrow for scrolling
                if (!isMobile && _showRightArrow)
                  Positioned(
                    right: 0,
                    top: 0,
                    bottom: 0,
                    child: _buildScrollArrow(false),
                  ),
                
                // Left fade effect
                if (_showLeftArrow)
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    child: Container(
                      width: 40,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            widget.backgroundColor,
                            widget.backgroundColor.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                
                // Right fade effect
                if (_showRightArrow)
                  Positioned(
                    right: 0,
                    top: 0,
                    bottom: 0,
                    child: Container(
                      width: 40,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerRight,
                          end: Alignment.centerLeft,
                          colors: [
                            widget.backgroundColor,
                            widget.backgroundColor.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScrollArrow(bool isLeft) {
    return AnimatedBuilder(
      animation: _bounceAnimation,
      builder: (context, child) {
        final offset = isLeft ? -_bounceAnimation.value : _bounceAnimation.value;
        
        return Transform.translate(
          offset: Offset(offset, 0),
          child: GestureDetector(
            onTap: () => _scrollTo(isLeft),
            child: Container(
              width: 36,
              height: 36,
              margin: EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.9),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  isLeft ? Icons.chevron_left : Icons.chevron_right,
                  size: 20,
                  color: Colors.black87,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
  Widget _buildFilterNavigation(BuildContext context, double height) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 360;
    
    return Align(
      alignment: widget.alignment,
      child: SingleChildScrollView(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: widget.filters.asMap().entries.map((entry) {
            final index = entry.key;
            final filter = entry.value;
            final isSelected = _isFilterSelected(filter);
            final name = _getFilterName(filter);
            
            // Calculate dynamic spacing based on screen size
            final horizontalSpacing = isSmallScreen ? 8.0 : 12.0;
            
            return Padding(
              padding: EdgeInsets.only(
                right: index == widget.filters.length - 1 ? 16 : horizontalSpacing / 2,
                left: index == 0 ? 0 : horizontalSpacing / 2,
              ),
              child: MouseRegion(
                onEnter: (_) => setState(() => _hoveredIndex = index),
                onExit: (_) => setState(() => _hoveredIndex = -1),
                child: widget.usePills 
                  ? _buildPillFilter(context, name, isSelected, index)
                  : _buildUnderlinedFilter(context, name, isSelected, index),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
  
  // Helper method to extract the name from either a CategoryModel or Map
  String _getFilterName(dynamic filter) {
    if (filter is CategoryModel) {
      return filter.name;
    } else if (filter is Map) {
      return filter['name'] as String;
    }
    return '';
  }
  
  // Helper method to determine if the filter is selected
  bool _isFilterSelected(dynamic filter) {
    if (filter is CategoryModel) {
      return filter.isSelected;
    } else if (filter is Map) {
      return filter['isSelected'] ?? false;
    }
    return false;
  }
  
  Widget _buildPillFilter(BuildContext context, String name, bool isSelected, int index) {
    final primaryColor = widget.activeColor ?? Theme.of(context).primaryColor;
    final isHovered = _hoveredIndex == index;
    
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _onFilterTap(index),
        borderRadius: BorderRadius.circular(24),
        splashColor: primaryColor.withValues(alpha: 0.1),
        highlightColor: primaryColor.withValues(alpha: 0.05),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: widget.pillPadding ?? const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected 
                ? primaryColor
                : (isHovered ? Colors.grey.withValues(alpha: 0.1) : Colors.transparent),
            border: Border.all(
              color: isSelected 
                  ? primaryColor
                  : (isHovered ? primaryColor.withValues(alpha: 0.5) : Colors.grey.withValues(alpha: 0.3)),
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: isSelected || isHovered ? [
              BoxShadow(
                color: primaryColor.withValues(alpha: 0.15),
                blurRadius: 8,
                offset: const Offset(0, 3),
              )
            ] : null,
          ),
          child: Text(
            name,
            style: TextStyle(
              fontSize: widget.fontSize ?? 14,
              fontWeight: isSelected || isHovered ? FontWeight.w600 : FontWeight.w500,
              color: isSelected 
                  ? Colors.white 
                  : (isHovered ? primaryColor : (widget.inactiveColor ?? Colors.grey.shade700)),
              letterSpacing: 0.3,
            ),
          ),
        ),
      ),
    );
  }
  
  Widget _buildUnderlinedFilter(BuildContext context, String name, bool isSelected, int index) {
    final textColor = widget.activeColor ?? Colors.black;
    final inactiveTextColor = widget.inactiveColor ?? Colors.grey.shade600;
    final isHovered = _hoveredIndex == index;
    
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _onFilterTap(index),
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                name,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: isSelected 
                      ? FontWeight.bold 
                      : (isHovered ? FontWeight.w600 : FontWeight.normal),
                  color: isSelected 
                      ? textColor 
                      : (isHovered ? textColor.withValues(alpha: 0.8) : inactiveTextColor),
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 6),
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                height: 2.5,
                width: isSelected 
                    ? name.length * 5.0 // Width based on text length
                    : (isHovered ? name.length * 2.0 : 0),
                decoration: BoxDecoration(
                  color: isSelected 
                      ? textColor 
                      : (isHovered ? textColor.withValues(alpha: 0.5) : Colors.transparent),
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