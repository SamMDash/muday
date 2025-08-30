import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../../shared/models/navigation_model.dart';
import '../../constants/design_system.dart';

class QuickFilters extends StatefulWidget {
  final List<dynamic> filters;
  final Function(int) onFilterSelected;
  final bool usePills;
  final Color backgroundColor;
  final bool useElevation;
  final Color? activeColor;
  final Color? inactiveColor;
  final double? height;
  final double? fontSize;
  final EdgeInsets? pillPadding;
  final Alignment alignment;

  const QuickFilters({
    super.key,
    required this.filters,
    required this.onFilterSelected,
    this.usePills = true,
    this.backgroundColor = Colors.white,
    this.useElevation = false,
    this.activeColor,
    this.inactiveColor,
    this.height,
    this.fontSize,
    this.pillPadding,
    this.alignment = Alignment.center,
  });

  @override
  State<QuickFilters> createState() => _QuickFiltersState();
}

class _QuickFiltersState extends State<QuickFilters>
    with SingleTickerProviderStateMixin {
  late final ScrollController _scrollController;
  int _hoveredIndex = -1;
  double _scrollPosition = 0.0;
  bool _showLeftArrow = false;
  bool _showRightArrow = true;
  late final AnimationController _bounceController;
  late final Animation<double> _bounceAnimation;

  // Cached widgets to reduce rebuilds
  final Map<String, Widget> _cachedFilters = {};

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_updateScrollArrows);

    _bounceController = AnimationController(
      duration: DesignSystem.animationMedium,
      vsync: this,
    );

    _bounceAnimation =
        TweenSequence<double>([
          TweenSequenceItem(tween: Tween(begin: 0.0, end: -2.0), weight: 1.0),
          TweenSequenceItem(tween: Tween(begin: -2.0, end: 2.0), weight: 1.0),
          TweenSequenceItem(tween: Tween(begin: 2.0, end: 0.0), weight: 1.0),
        ]).animate(
          CurvedAnimation(parent: _bounceController, curve: Curves.easeInOut),
        );
  }

  @override
  void dispose() {
    _scrollController.removeListener(_updateScrollArrows);
    _scrollController.dispose();
    _bounceController.dispose();
    _cachedFilters.clear();
    super.dispose();
  }

  @override
  void didUpdateWidget(QuickFilters oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Clear cache if relevant properties changed
    if (widget.filters != oldWidget.filters ||
        widget.activeColor != oldWidget.activeColor ||
        widget.inactiveColor != oldWidget.inactiveColor ||
        widget.fontSize != oldWidget.fontSize ||
        widget.pillPadding != oldWidget.pillPadding ||
        widget.usePills != oldWidget.usePills) {
      _cachedFilters.clear();
    }
  }

  void _updateScrollArrows() {
    final scrollPosition = _scrollController.position.pixels;
    final showLeftArrow = scrollPosition > 10;
    final showRightArrow =
        _scrollController.position.maxScrollExtent - scrollPosition > 10;

    // Only update state if values have changed
    if (_showLeftArrow != showLeftArrow ||
        _showRightArrow != showRightArrow ||
        _scrollPosition != scrollPosition) {
      setState(() {
        _scrollPosition = scrollPosition;
        _showLeftArrow = showLeftArrow;
        _showRightArrow = showRightArrow;
      });
    }
  }

  void _scrollTo(bool scrollLeft) {
    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final size = renderBox.size;
    final scrollAmount = size.width * 0.3;

    if (scrollLeft) {
      final newPosition = (_scrollPosition - scrollAmount).clamp(
        0.0,
        _scrollController.position.maxScrollExtent,
      );
      _scrollController.animateTo(
        newPosition,
        duration: DesignSystem.animationMedium,
        curve: Curves.easeOutCubic,
      );
    } else {
      final newPosition = (_scrollPosition + scrollAmount).clamp(
        0.0,
        _scrollController.position.maxScrollExtent,
      );
      _scrollController.animateTo(
        newPosition,
        duration: DesignSystem.animationMedium,
        curve: Curves.easeOutCubic,
      );
    }

    _bounceController.reset();
    _bounceController.forward();
  }

  void _onFilterTap(int index) {
    HapticFeedback.lightImpact();
    widget.onFilterSelected(index);
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = DesignSystem.isMobile(context);

    final height =
        widget.height ??
        DesignSystem.getResponsiveValue(
          context,
          mobile: 50.0,
          tablet: 56.0,
          desktop: 60.0,
        );

    final horizontalPadding = DesignSystem.getResponsiveValue(
      context,
      mobile: DesignSystem.spaceSM,
      tablet: DesignSystem.spaceMD,
      desktop: DesignSystem.spaceLG,
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: widget.backgroundColor,
        boxShadow: widget.useElevation ? DesignSystem.shadowSM : null,
      ),
      child: Align(
        alignment: widget.alignment,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: DesignSystem.maxContentWidth),
          child: SizedBox(
            height: height,
            child: Padding(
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

                  // Left fade effect - using const constructor for gradient colors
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

                  // Right fade effect - using const constructor for gradient colors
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
      ),
    );
  }

  Widget _buildScrollArrow(bool isLeft) {
    return AnimatedBuilder(
      animation: _bounceAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(
            isLeft ? _bounceAnimation.value : -_bounceAnimation.value,
            0,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _scrollTo(isLeft),
              borderRadius: BorderRadius.circular(DesignSystem.radiusFull),
              child: Container(
                width: DesignSystem.iconSizeLG,
                height: DesignSystem.iconSizeLG,
                decoration: BoxDecoration(
                  color: DesignSystem.background,
                  borderRadius: BorderRadius.circular(DesignSystem.radiusFull),
                  border: Border.all(color: DesignSystem.outline, width: 1),
                  boxShadow: DesignSystem.shadowSM,
                ),
                child: Icon(
                  isLeft
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
                  color: DesignSystem.primary,
                  size: DesignSystem.iconSizeSM,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // Filter navigation with optimized rendering
  Widget _buildFilterNavigation(BuildContext context, double height) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 360;
    final horizontalSpacing = isSmallScreen ? 8.0 : 12.0;

    // Use RepaintBoundary to optimize scrolling performance
    return RepaintBoundary(
      child: Align(
        alignment: widget.alignment,
        child: SingleChildScrollView(
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: widget.filters.asMap().entries.map((entry) {
              final index = entry.key;
              final filter = entry.value;
              final isSelected = _isFilterSelected(filter);
              final name = _getFilterName(filter);

              // Create a unique cache key for this filter
              final cacheKey = '$name-$isSelected-${_hoveredIndex == index}';

              return Padding(
                padding: EdgeInsets.only(
                  right: index == widget.filters.length - 1
                      ? 16
                      : horizontalSpacing / 2,
                  left: index == 0 ? 0 : horizontalSpacing / 2,
                ),
                child: MouseRegion(
                  onEnter: (_) => setState(() => _hoveredIndex = index),
                  onExit: (_) => setState(() => _hoveredIndex = -1),
                  child: widget.usePills
                      ? _getCachedPillFilter(
                          context,
                          name,
                          isSelected,
                          index,
                          cacheKey,
                        )
                      : _getCachedUnderlinedFilter(
                          context,
                          name,
                          isSelected,
                          index,
                          cacheKey,
                        ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  // Caching mechanism for pill filters
  Widget _getCachedPillFilter(
    BuildContext context,
    String name,
    bool isSelected,
    int index,
    String cacheKey,
  ) {
    if (!_cachedFilters.containsKey(cacheKey)) {
      _cachedFilters[cacheKey] = _buildPillFilter(
        context,
        name,
        isSelected,
        index,
      );
    }
    return _cachedFilters[cacheKey]!;
  }

  // Caching mechanism for underlined filters
  Widget _getCachedUnderlinedFilter(
    BuildContext context,
    String name,
    bool isSelected,
    int index,
    String cacheKey,
  ) {
    if (!_cachedFilters.containsKey(cacheKey)) {
      _cachedFilters[cacheKey] = _buildUnderlinedFilter(
        context,
        name,
        isSelected,
        index,
      );
    }
    return _cachedFilters[cacheKey]!;
  }

  // Helper method to extract the name from either a CatalogItem or Map
  String _getFilterName(dynamic filter) {
    if (filter is CatalogItem) {
      return filter.name;
    } else if (filter is Map) {
      return filter['name'] as String;
    }
    return '';
  }

  // Helper method to determine if the filter is selected
  bool _isFilterSelected(dynamic filter) {
    if (filter is CatalogItem) {
      return filter.isSelected;
    } else if (filter is Map) {
      return filter['isSelected'] ?? false;
    }
    return false;
  }

  Widget _buildPillFilter(
    BuildContext context,
    String name,
    bool isSelected,
    int index,
  ) {
    final primaryColor = widget.activeColor ?? DesignSystem.primary;
    final isHovered = _hoveredIndex == index;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _onFilterTap(index),
        borderRadius: BorderRadius.circular(DesignSystem.radiusFull),
        splashColor: primaryColor.withValues(alpha: 0.1),
        highlightColor: primaryColor.withValues(alpha: 0.05),
        child: AnimatedContainer(
          duration: DesignSystem.animationFast,
          padding:
              widget.pillPadding ??
              EdgeInsets.symmetric(
                horizontal: DesignSystem.spaceMD,
                vertical: DesignSystem.spaceSM,
              ),
          decoration: BoxDecoration(
            color: isSelected
                ? primaryColor
                : (isHovered
                      ? DesignSystem.surfaceVariant
                      : Colors.transparent),
            border: Border.all(
              color: isSelected
                  ? primaryColor
                  : (isHovered
                        ? primaryColor.withValues(alpha: 0.3)
                        : DesignSystem.outline),
              width: 1,
            ),
            borderRadius: BorderRadius.circular(DesignSystem.radiusFull),
            boxShadow: isSelected ? DesignSystem.shadowSM : null,
          ),
          child: Text(
            name,
            style:
                (widget.fontSize != null
                        ? DesignSystem.labelMedium.copyWith(
                            fontSize: widget.fontSize,
                          )
                        : DesignSystem.labelMedium)
                    .copyWith(
                      fontWeight: isSelected || isHovered
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: isSelected
                          ? DesignSystem.onPrimary
                          : (isHovered
                                ? primaryColor
                                : (widget.inactiveColor ??
                                      DesignSystem.onSurfaceVariant)),
                      letterSpacing: 0.3,
                    ),
          ),
        ),
      ),
    );
  }

  Widget _buildUnderlinedFilter(
    BuildContext context,
    String name,
    bool isSelected,
    int index,
  ) {
    final textColor = widget.activeColor ?? DesignSystem.primary;
    final inactiveTextColor =
        widget.inactiveColor ?? DesignSystem.onSurfaceVariant;
    final isHovered = _hoveredIndex == index;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _onFilterTap(index),
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: AnimatedContainer(
          duration: DesignSystem.animationFast,
          padding: EdgeInsets.symmetric(
            vertical: DesignSystem.spaceSM,
            horizontal: DesignSystem.spaceXS,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                name,
                style: DesignSystem.labelLarge.copyWith(
                  fontWeight: isSelected
                      ? FontWeight.w600
                      : (isHovered ? FontWeight.w500 : FontWeight.w400),
                  color: isSelected
                      ? textColor
                      : (isHovered
                            ? textColor.withValues(alpha: 0.8)
                            : inactiveTextColor),
                ),
              ),
              SizedBox(height: DesignSystem.spaceXS),
              AnimatedContainer(
                duration: DesignSystem.animationMedium,
                curve: Curves.easeInOut,
                height: 2,
                width: isSelected
                    ? name.length * 4.0
                    : (isHovered ? name.length * 2.0 : 0),
                decoration: BoxDecoration(
                  color: isSelected
                      ? textColor
                      : (isHovered
                            ? textColor.withValues(alpha: 0.5)
                            : Colors.transparent),
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
