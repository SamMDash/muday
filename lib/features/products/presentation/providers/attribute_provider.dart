import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/attribute_models.dart';
import '../../services/attribute_service.dart';

/// Provider for attribute service
final attributeServiceProvider = Provider<AttributeService>((ref) {
  return AttributeService();
});

/// State class for category attributes
class CategoryAttributesState {
  final Map<String, AttributeDefinition> attributes;
  final bool isLoading;
  final String? error;
  final String? currentCategory;

  const CategoryAttributesState({
    this.attributes = const {},
    this.isLoading = false,
    this.error,
    this.currentCategory,
  });

  CategoryAttributesState copyWith({
    Map<String, AttributeDefinition>? attributes,
    bool? isLoading,
    Object? error = _copyWithNoChange,
    Object? currentCategory = _copyWithNoChange,
  }) {
    return CategoryAttributesState(
      attributes: attributes ?? this.attributes,
      isLoading: isLoading ?? this.isLoading,
      error:
          identical(error, _copyWithNoChange) ? this.error : error as String?,
      currentCategory:
          identical(currentCategory, _copyWithNoChange)
              ? this.currentCategory
              : currentCategory as String?,
    );
  }
}

const Object _copyWithNoChange = Object();

/// Notifier for managing category attributes
class CategoryAttributesNotifier
    extends StateNotifier<CategoryAttributesState> {
  final AttributeService _attributeService;

  CategoryAttributesNotifier(this._attributeService)
    : super(const CategoryAttributesState());

  /// Load attributes for a specific category
  Future<void> loadCategoryAttributes(
    String category, {
    bool forceReload = false,
  }) async {
    if (category.isEmpty) return;

    // Don't reload if we already have data for this category (unless forced)
    if (!forceReload &&
        state.currentCategory == category &&
        state.attributes.isNotEmpty) {
      return;
    }

    state = state.copyWith(
      isLoading: true,
      error: null,
      currentCategory: category,
    );

    try {
      var attributes = await _attributeService.getCategoryAttributes(category);

      // Keep color selection usable even when category attributes endpoint
      // returns empty by loading global colors as fallback.
      if (attributes['color']?.values.isEmpty ?? true) {
        final fallbackColors = await _attributeService.getColors();
        if (fallbackColors.isNotEmpty) {
          attributes = {
            ...attributes,
            'color': AttributeDefinition(
              id: 'fallback-colors-$category',
              name: 'Color',
              type: AttributeType.color,
              category: category,
              values: fallbackColors,
            ),
          };
        }
      }

      state = state.copyWith(
        attributes: attributes,
        isLoading: false,
        error: null,
      );

      if (attributes.isEmpty) {
        state = state.copyWith(
          error: 'No attributes available for "$category" right now.',
        );
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load attributes: $e',
      );
    }
  }

  /// Clear current attributes (useful when category changes)
  void clearAttributes() {
    state = const CategoryAttributesState();
  }

  /// Add a custom color to the current state (optimistic update)
  void addColorToState(AttributeValue color) {
    final currentColorAttr = state.attributes['color'];
    if (currentColorAttr == null) return;

    final updatedValues = [...currentColorAttr.values, color];
    final updatedColorAttr = AttributeDefinition(
      id: currentColorAttr.id,
      name: currentColorAttr.name,
      type: currentColorAttr.type,
      category: currentColorAttr.category,
      values: updatedValues,
      isRequired: currentColorAttr.isRequired,
      allowMultiSelect: currentColorAttr.allowMultiSelect,
      isActive: currentColorAttr.isActive,
      createdAt: currentColorAttr.createdAt,
      updatedAt: currentColorAttr.updatedAt,
    );

    final updatedAttributes = Map<String, AttributeDefinition>.from(
      state.attributes,
    );
    updatedAttributes['color'] = updatedColorAttr;

    state = state.copyWith(attributes: updatedAttributes);
  }

  /// Remove a color from the current state (optimistic update)
  void removeColorFromState(String colorId) {
    final currentColorAttr = state.attributes['color'];
    if (currentColorAttr == null) return;

    final updatedValues =
        currentColorAttr.values.where((c) => c.id != colorId).toList();
    final updatedColorAttr = AttributeDefinition(
      id: currentColorAttr.id,
      name: currentColorAttr.name,
      type: currentColorAttr.type,
      category: currentColorAttr.category,
      values: updatedValues,
      isRequired: currentColorAttr.isRequired,
      allowMultiSelect: currentColorAttr.allowMultiSelect,
      isActive: currentColorAttr.isActive,
      createdAt: currentColorAttr.createdAt,
      updatedAt: currentColorAttr.updatedAt,
    );

    final updatedAttributes = Map<String, AttributeDefinition>.from(
      state.attributes,
    );
    updatedAttributes['color'] = updatedColorAttr;

    state = state.copyWith(attributes: updatedAttributes);
  }

  /// Get specific attribute values by type
  List<AttributeValue> getAttributeValues(String attributeType) {
    final attribute = state.attributes[attributeType];
    return attribute?.values ?? [];
  }

  /// Check if a specific attribute type is available
  bool hasAttribute(String attributeType) {
    return state.attributes.containsKey(attributeType);
  }
}

/// Provider for category attributes
final categoryAttributesProvider =
    StateNotifierProvider<CategoryAttributesNotifier, CategoryAttributesState>((
      ref,
    ) {
      final attributeService = ref.watch(attributeServiceProvider);
      return CategoryAttributesNotifier(attributeService);
    });

/// Provider for colors based on current category
final categoryColorsProvider = Provider<List<AttributeValue>>((ref) {
  final attributesState = ref.watch(categoryAttributesProvider);
  return attributesState.attributes['color']?.values ?? [];
});

/// Provider for sizes based on current category
final categorySizesProvider = Provider<List<AttributeValue>>((ref) {
  final attributesState = ref.watch(categoryAttributesProvider);
  return attributesState.attributes['size']?.values ?? [];
});

/// Provider for materials based on current category
final categoryMaterialsProvider = Provider<List<AttributeValue>>((ref) {
  final attributesState = ref.watch(categoryAttributesProvider);
  return attributesState.attributes['material']?.values ?? [];
});

/// State for selected product attributes
class ProductAttributesState {
  final List<String> selectedColorIds;
  final List<String> selectedSizeIds;
  final List<String> selectedMaterialIds;
  final List<String> selectedTags;
  final List<String> selectedOccasions;

  const ProductAttributesState({
    this.selectedColorIds = const [],
    this.selectedSizeIds = const [],
    this.selectedMaterialIds = const [],
    this.selectedTags = const [],
    this.selectedOccasions = const [],
  });

  ProductAttributesState copyWith({
    List<String>? selectedColorIds,
    List<String>? selectedSizeIds,
    List<String>? selectedMaterialIds,
    List<String>? selectedTags,
    List<String>? selectedOccasions,
  }) {
    return ProductAttributesState(
      selectedColorIds: selectedColorIds ?? this.selectedColorIds,
      selectedSizeIds: selectedSizeIds ?? this.selectedSizeIds,
      selectedMaterialIds: selectedMaterialIds ?? this.selectedMaterialIds,
      selectedTags: selectedTags ?? this.selectedTags,
      selectedOccasions: selectedOccasions ?? this.selectedOccasions,
    );
  }
}

/// Notifier for managing selected product attributes
class ProductAttributesNotifier extends StateNotifier<ProductAttributesState> {
  ProductAttributesNotifier() : super(const ProductAttributesState());

  void updateSelectedColors(List<String> colorIds) {
    state = state.copyWith(selectedColorIds: colorIds);
  }

  void updateSelectedSizes(List<String> sizeIds) {
    state = state.copyWith(selectedSizeIds: sizeIds);
  }

  void updateSelectedMaterials(List<String> materialIds) {
    state = state.copyWith(selectedMaterialIds: materialIds);
  }

  void updateSelectedTags(List<String> tags) {
    state = state.copyWith(selectedTags: tags);
  }

  void updateSelectedOccasions(List<String> occasions) {
    state = state.copyWith(selectedOccasions: occasions);
  }

  /// Clear all selections (useful when category changes)
  void clearSelections() {
    state = const ProductAttributesState();
  }

  /// Generate variants based on selected attributes
  List<ProductVariant> generateVariants() {
    final variants = <ProductVariant>[];

    // Generate variants for color and size combinations
    for (final colorId in state.selectedColorIds) {
      for (final sizeId in state.selectedSizeIds) {
        final variant = ProductVariant(
          id: '${colorId}_$sizeId',
          productId: '', // Will be set when product is created
          attributes: {'color': colorId, 'size': sizeId}, // IDs for queries
          attributeLabels: {
            'color': colorId, // Will be replaced with actual label by backend
            'size': sizeId, // Will be replaced with actual label by backend
          },
          stock: 0, // Will be set by user
          sku: '', // Will be generated
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        variants.add(variant);
      }
    }

    return variants;
  }
}

/// Provider for selected product attributes
final productAttributesProvider =
    StateNotifierProvider<ProductAttributesNotifier, ProductAttributesState>((
      ref,
    ) {
      return ProductAttributesNotifier();
    });

/// Provider for generated variants
final productVariantsProvider = Provider<List<ProductVariant>>((ref) {
  final attributesNotifier = ref.watch(productAttributesProvider.notifier);
  return attributesNotifier.generateVariants();
});
