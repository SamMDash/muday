import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/models/navigation_model.dart';
import '../../../../shared/services/navigation_service.dart';

class CategorySelectionWidget extends ConsumerStatefulWidget {
  final String? selectedPrimaryCategory;
  final String? selectedSecondaryCategory;
  final String? selectedSection;
  final String? selectedTertiaryCategory;
  final Function(String?) onPrimaryCategoryChanged;
  final Function(String?) onSecondaryCategoryChanged;
  final Function(String?) onSectionChanged;
  final Function(String?) onTertiaryCategoryChanged;

  const CategorySelectionWidget({
    super.key,
    this.selectedPrimaryCategory,
    this.selectedSecondaryCategory,
    this.selectedSection,
    this.selectedTertiaryCategory,
    required this.onPrimaryCategoryChanged,
    required this.onSecondaryCategoryChanged,
    required this.onSectionChanged,
    required this.onTertiaryCategoryChanged,
  });

  @override
  ConsumerState<CategorySelectionWidget> createState() =>
      _CategorySelectionWidgetState();
}

class _CategorySelectionWidgetState
    extends ConsumerState<CategorySelectionWidget> {
  List<String> _primaryCategories = [];
  List<CatalogItem> _secondaryCategories = [];
  List<String> _sections = [];
  List<String> _tertiaryCategories = [];

  bool _isLoadingPrimary = false;
  bool _isLoadingSecondary = false;
  bool _isLoadingSections = false;
  bool _isLoadingTertiary = false;

  @override
  void initState() {
    super.initState();
    _loadPrimaryCategories();
  }

  @override
  void didUpdateWidget(CategorySelectionWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Reload secondary categories if primary category changed
    if (widget.selectedPrimaryCategory != oldWidget.selectedPrimaryCategory) {
      if (widget.selectedPrimaryCategory != null) {
        _loadSecondaryCategories(widget.selectedPrimaryCategory!);
      } else {
        _clearSecondaryCategories();
      }
    }

    // Reload sections if secondary category changed
    if (widget.selectedSecondaryCategory !=
        oldWidget.selectedSecondaryCategory) {
      if (widget.selectedSecondaryCategory != null &&
          widget.selectedPrimaryCategory != null) {
        _loadSections(
          widget.selectedPrimaryCategory!,
          widget.selectedSecondaryCategory!,
        );
      } else {
        _clearSections();
      }
    }

    // Reload tertiary categories if section changed
    if (widget.selectedSection != oldWidget.selectedSection) {
      if (widget.selectedSection != null &&
          widget.selectedSecondaryCategory != null) {
        _loadTertiaryCategories(
          widget.selectedSecondaryCategory!,
          widget.selectedSection!,
        );
      } else {
        _clearTertiaryCategories();
      }
    }
  }

  Future<void> _loadPrimaryCategories() async {
    setState(() {
      _isLoadingPrimary = true;
    });

    try {
      final categories = await NavigationService.getAllPrimaryCategories();
      setState(() {
        _primaryCategories = categories;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading categories: $e')));
      }
    } finally {
      setState(() {
        _isLoadingPrimary = false;
      });
    }
  }

  Future<void> _loadSecondaryCategories(String primaryCategory) async {
    setState(() {
      _isLoadingSecondary = true;
    });

    try {
      final categories = await NavigationService.getSecondaryCategories(
        primaryCategory,
      );
      setState(() {
        _secondaryCategories = categories;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading secondary categories: $e')),
        );
      }
    } finally {
      setState(() {
        _isLoadingSecondary = false;
      });
    }
  }

  Future<void> _loadSections(
    String primaryCategory,
    String secondaryCategory,
  ) async {
    setState(() {
      _isLoadingSections = true;
    });

    try {
      // Find the selected secondary category and get its sections
      final selectedCategory = _secondaryCategories.firstWhere(
        (category) => category.name == secondaryCategory,
        orElse: () => const CatalogItem(id: '', name: ''),
      );

      if (selectedCategory.name.isNotEmpty) {
        setState(() {
          _sections = selectedCategory.sections.keys.toList();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading sections: $e')));
      }
    } finally {
      setState(() {
        _isLoadingSections = false;
      });
    }
  }

  Future<void> _loadTertiaryCategories(
    String secondaryCategory,
    String section,
  ) async {
    setState(() {
      _isLoadingTertiary = true;
    });

    try {
      // Find the selected secondary category and get tertiary categories for the section
      final selectedCategory = _secondaryCategories.firstWhere(
        (category) => category.name == secondaryCategory,
        orElse: () => const CatalogItem(id: '', name: ''),
      );

      if (selectedCategory.name.isNotEmpty &&
          selectedCategory.sections.containsKey(section)) {
        setState(() {
          _tertiaryCategories = selectedCategory.sections[section] ?? [];
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading tertiary categories: $e')),
        );
      }
    } finally {
      setState(() {
        _isLoadingTertiary = false;
      });
    }
  }

  void _clearSecondaryCategories() {
    setState(() {
      _secondaryCategories = [];
    });
    _clearSections();
  }

  void _clearSections() {
    setState(() {
      _sections = [];
    });
    _clearTertiaryCategories();
  }

  void _clearTertiaryCategories() {
    setState(() {
      _tertiaryCategories = [];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      color: Colors.grey[50],
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.all(5),
                  child: const Icon(
                    Icons.category_outlined,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'Category & Classification',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _buildDropdownField(
              label: 'Primary Category *',
              value: widget.selectedPrimaryCategory,
              items: _primaryCategories,
              onChanged: (value) {
                widget.onPrimaryCategoryChanged(value);
                if (value != null) {
                  _loadSecondaryCategories(value);
                }
              },
              isLoading: _isLoadingPrimary,
            ),
            const SizedBox(height: 14),
            _buildDropdownField(
              label: 'Secondary Category',
              value: widget.selectedSecondaryCategory,
              items: _secondaryCategories.map((cat) => cat.name).toList(),
              onChanged: (value) {
                widget.onSecondaryCategoryChanged(value);
                if (value != null && widget.selectedPrimaryCategory != null) {
                  _loadSections(widget.selectedPrimaryCategory!, value);
                }
              },
              isLoading: _isLoadingSecondary,
              enabled: widget.selectedPrimaryCategory != null,
            ),
            const SizedBox(height: 14),
            _buildDropdownField(
              label: 'Section',
              value: widget.selectedSection,
              items: _sections,
              onChanged: (value) {
                widget.onSectionChanged(value);
                if (value != null && widget.selectedSecondaryCategory != null) {
                  _loadTertiaryCategories(
                    widget.selectedSecondaryCategory!,
                    value,
                  );
                }
              },
              isLoading: _isLoadingSections,
              enabled: widget.selectedSecondaryCategory != null,
            ),
            const SizedBox(height: 14),
            _buildDropdownField(
              label: 'Tertiary Category',
              value: widget.selectedTertiaryCategory,
              items: _tertiaryCategories,
              onChanged: widget.onTertiaryCategoryChanged,
              isLoading: _isLoadingTertiary,
              enabled: widget.selectedSection != null,
            ),
            const SizedBox(height: 18),
            if (widget.selectedPrimaryCategory != null)
              _buildCategoryBreadcrumb(),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String? value,
    required List<String> items,
    required Function(String?) onChanged,
    required bool isLoading,
    bool enabled = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: value,
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            filled: true,
            fillColor: Colors.white,
            enabled: enabled && !isLoading,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            suffixIcon:
                isLoading
                    ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: Padding(
                        padding: EdgeInsets.all(12.0),
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                    : null,
          ),
          hint: Text(
            isLoading
                ? 'Loading...'
                : enabled
                ? 'Select $label'
                : 'Select previous category first',
            style: const TextStyle(fontSize: 15),
          ),
          items:
              items.map((item) {
                return DropdownMenuItem<String>(
                  value: item,
                  child: Text(item, style: const TextStyle(fontSize: 15)),
                );
              }).toList(),
          onChanged: enabled && !isLoading ? onChanged : null,
          validator:
              label.contains('*')
                  ? (value) {
                    if (value == null || value.isEmpty) {
                      return '$label is required';
                    }
                    return null;
                  }
                  : null,
        ),
      ],
    );
  }

  Widget _buildCategoryBreadcrumb() {
    final breadcrumbs = <String>[];

    if (widget.selectedPrimaryCategory != null) {
      breadcrumbs.add(widget.selectedPrimaryCategory!);
    }
    if (widget.selectedSecondaryCategory != null) {
      breadcrumbs.add(widget.selectedSecondaryCategory!);
    }
    if (widget.selectedSection != null) {
      breadcrumbs.add(widget.selectedSection!);
    }
    if (widget.selectedTertiaryCategory != null) {
      breadcrumbs.add(widget.selectedTertiaryCategory!);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.04),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.chevron_right, size: 18, color: Colors.black54),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              breadcrumbs.join('  >  '),
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15,
                color: Colors.black87,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
