import 'package:flutter/material.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/core/design/app_design_system.dart';

class CategoryFilterBar extends StatefulWidget {
  final TextStyle? selectedStyle;
  final TextStyle? unselectedStyle;
  final ValueChanged<String>? onCategorySelected;

  const CategoryFilterBar({
    this.selectedStyle,
    this.unselectedStyle,
    this.onCategorySelected,
    super.key,
  });

  @override
  CategoryFilterBarState createState() => CategoryFilterBarState();
}

class CategoryFilterBarState extends State<CategoryFilterBar> {
  List<String> categories = [];
  String? _selectedCategory;
  bool _isLoading = false;
  String? _errorMessage;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final loadedCategories = await ProductService().getCategories();
      if (!mounted) return;
      setState(() {
        categories = loadedCategories;
        if (categories.isNotEmpty) _selectedCategory = categories.first;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load categories. Tap to retry.';
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _handleCategorySelect(String category) {
    setState(() => _selectedCategory = category);
    widget.onCategorySelected?.call(category);
  }

  Widget _buildCategoryChip(String category) {
    final isSelected = _selectedCategory == category;
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: ChoiceChip(
        label: Text(
          category,
          style:
              isSelected
                  ? widget.selectedStyle?.copyWith(color: AppDesignSystem.onPrimary) ??
                      TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppDesignSystem.onPrimary,
                      )
                  : widget.unselectedStyle ??
                      TextStyle(
                        fontSize: 14,
                        color: theme.textTheme.bodyLarge?.color,
                      ),
        ),
        selected: isSelected,
        onSelected: (_) => _handleCategorySelect(category),
        backgroundColor: AppDesignSystem.surface,
        selectedColor: AppDesignSystem.primary,
        shape: StadiumBorder(
          side: BorderSide(
            color:
                isSelected
                    ? theme.primaryColor
                    : theme.dividerColor.withAlpha((0.5 * 255).toInt()),
          ),
        ),
      ),
    );
  }

  Widget _buildScrollControls() {
    final theme = Theme.of(context);

    return Row(
      children: [
        IconButton(
          icon: Container(
            decoration: BoxDecoration(
              color: theme.cardColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppDesignSystem.shadow.withValues(alpha: 0.08),
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Icon(Icons.chevron_left, color: AppDesignSystem.primary),
          ),
          onPressed:
              () => _scrollController.animateTo(
                _scrollController.offset - 100,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
              ),
          tooltip: 'Scroll left',
        ),
        const SizedBox(width: 4),
        IconButton(
          icon: Container(
            decoration: BoxDecoration(
              color: theme.cardColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Icon(Icons.chevron_right, color: theme.primaryColor),
          ),
          onPressed:
              () => _scrollController.animateTo(
                _scrollController.offset + 100,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
              ),
          tooltip: 'Scroll right',
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        boxShadow: [
          BoxShadow(color: AppDesignSystem.shadow.withValues(alpha: 0.06), blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child:
          _isLoading
              ? Center(child: CircularProgressIndicator())
              : _errorMessage != null
              ? GestureDetector(
                onTap: _loadCategories,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                ),
              )
              : Row(
                children: [
                  _buildScrollControls(),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      scrollDirection: Axis.horizontal,
                      physics: BouncingScrollPhysics(),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8.0),
                        child: Row(
                          children:
                              categories
                                  .map(
                                    (category) => _buildCategoryChip(category),
                                  )
                                  .toList(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
    );
  }
}
