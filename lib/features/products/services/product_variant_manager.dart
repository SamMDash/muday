import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/core/utils/app_logger.dart';

final logger = AppLogger.getModuleLogger('ProductVariants');

/// Professional Product Variants Management System
/// Handles complex product variations with SKU management and inventory tracking
class ProductVariantManager {
  
  /// Generate all possible variants for a product
  static List<ProductVariant> generateVariants({
    required String baseProductId,
    required List<VariantAttribute> attributes,
    Map<String, dynamic>? baseData,
  }) {
    final variants = <ProductVariant>[];
    
    // Generate all combinations of attribute values
    final combinations = _generateAttributeCombinations(attributes);
    
    for (int i = 0; i < combinations.length; i++) {
      final combination = combinations[i];
      final variant = ProductVariant(
        id: '${baseProductId}_variant_$i',
        baseProductId: baseProductId,
        sku: _generateSKU(baseProductId, combination),
        attributes: combination,
        price: baseData?['price'] ?? 0.0,
        compareAtPrice: baseData?['compareAtPrice'],
        costPrice: baseData?['costPrice'],
        inventory: VariantInventory(
          quantity: 0,
          reservedQuantity: 0,
          availableQuantity: 0,
          lowStockThreshold: 5,
          trackQuantity: true,
          allowBackorders: false,
        ),
        isActive: true,
        position: i,
        weight: baseData?['weight'],
        dimensions: baseData?['dimensions'] != null 
            ? ProductDimensions.fromMap(baseData!['dimensions'])
            : null,
        metaData: {},
        createdAt: DateTime.now(),
      );
      
      variants.add(variant);
    }
    
    logger.i('Generated ${variants.length} variants for product $baseProductId');
    return variants;
  }

  /// Generate SKU based on product and attributes
  static String _generateSKU(String baseProductId, List<VariantAttributeValue> attributes) {
    final baseSKU = baseProductId.toUpperCase().replaceAll(' ', '');
    final attributeCodes = attributes.map((attr) => 
        '${attr.name.substring(0, 2).toUpperCase()}${attr.value.substring(0, 2).toUpperCase()}'
    ).join('-');
    
    return '$baseSKU-$attributeCodes';
  }

  /// Generate all possible combinations of attribute values
  static List<List<VariantAttributeValue>> _generateAttributeCombinations(List<VariantAttribute> attributes) {
    if (attributes.isEmpty) return [[]];
    
    final combinations = <List<VariantAttributeValue>>[];
    
    void _generateCombos(int index, List<VariantAttributeValue> current) {
      if (index >= attributes.length) {
        combinations.add(List.from(current));
        return;
      }
      
      final attribute = attributes[index];
      for (final value in attribute.values) {
        current.add(VariantAttributeValue(
          name: attribute.name,
          value: value.value,
          displayName: value.displayName ?? value.value,
          sortOrder: value.sortOrder,
          hexColor: value.hexColor,
          imageUrl: value.imageUrl,
        ));
        _generateCombos(index + 1, current);
        current.removeLast();
      }
    }
    
    _generateCombos(0, []);
    return combinations;
  }

  /// Optimize variants by removing duplicates and invalid combinations
  static List<ProductVariant> optimizeVariants(List<ProductVariant> variants) {
    final optimized = <ProductVariant>[];
    final seenCombinations = <String>{};
    
    for (final variant in variants) {
      final combinationKey = variant.attributes
          .map((attr) => '${attr.name}:${attr.value}')
          .join('|');
      
      if (!seenCombinations.contains(combinationKey)) {
        seenCombinations.add(combinationKey);
        optimized.add(variant);
      }
    }
    
    logger.i('Optimized ${variants.length} variants to ${optimized.length}');
    return optimized;
  }

  /// Group variants by attribute for easier management
  static Map<String, List<ProductVariant>> groupVariantsByAttribute(
    List<ProductVariant> variants,
    String attributeName,
  ) {
    final groups = <String, List<ProductVariant>>{};
    
    for (final variant in variants) {
      final attributeValue = variant.attributes
          .firstWhere((attr) => attr.name == attributeName, orElse: () => 
              VariantAttributeValue(name: attributeName, value: 'Unknown'))
          .value;
      
      groups[attributeValue] ??= [];
      groups[attributeValue]!.add(variant);
    }
    
    return groups;
  }

  /// Calculate pricing for variants based on base price and modifiers
  static ProductVariant calculateVariantPricing(
    ProductVariant variant,
    double basePrice,
    List<PriceModifier> priceModifiers,
  ) {
    double finalPrice = basePrice;
    
    for (final modifier in priceModifiers) {
      if (_variantMatchesModifier(variant, modifier)) {
        switch (modifier.type) {
          case PriceModifierType.fixed:
            finalPrice += modifier.value;
            break;
          case PriceModifierType.percentage:
            finalPrice *= (1 + modifier.value / 100);
            break;
          case PriceModifierType.multiply:
            finalPrice *= modifier.value;
            break;
        }
      }
    }
    
    return variant.copyWith(price: finalPrice);
  }

  /// Check if variant matches price modifier conditions
  static bool _variantMatchesModifier(ProductVariant variant, PriceModifier modifier) {
    for (final condition in modifier.conditions) {
      final variantAttribute = variant.attributes
          .where((attr) => attr.name == condition.attributeName)
          .firstOrNull;
      
      if (variantAttribute == null) continue;
      
      switch (condition.operator) {
        case ConditionOperator.equals:
          if (variantAttribute.value != condition.value) return false;
          break;
        case ConditionOperator.contains:
          if (!variantAttribute.value.toLowerCase().contains(condition.value.toLowerCase())) return false;
          break;
        case ConditionOperator.startsWith:
          if (!variantAttribute.value.toLowerCase().startsWith(condition.value.toLowerCase())) return false;
          break;
      }
    }
    
    return true;
  }

  /// Validate variant data for consistency and completeness
  static ValidationResult validateVariants(List<ProductVariant> variants) {
    final errors = <String>[];
    final warnings = <String>[];
    
    // Check for duplicate SKUs
    final skus = <String>[];
    for (final variant in variants) {
      if (skus.contains(variant.sku)) {
        errors.add('Duplicate SKU found: ${variant.sku}');
      }
      skus.add(variant.sku);
    }
    
    // Check for missing required attributes
    final requiredAttributes = {'Color', 'Size'}; // Example required attributes
    for (final variant in variants) {
      final variantAttributeNames = variant.attributes.map((a) => a.name).toSet();
      final missingRequired = requiredAttributes.difference(variantAttributeNames);
      
      if (missingRequired.isNotEmpty) {
        warnings.add('Variant ${variant.sku} missing required attributes: ${missingRequired.join(', ')}');
      }
    }
    
    // Check for pricing inconsistencies
    final priceGroups = <String, List<double>>{};
    for (final variant in variants) {
      final key = variant.attributes
          .where((a) => a.name != 'Color') // Exclude color from price grouping
          .map((a) => a.value)
          .join('-');
      
      priceGroups[key] ??= [];
      priceGroups[key]!.add(variant.price);
    }
    
    for (final entry in priceGroups.entries) {
      final prices = entry.value.toSet();
      if (prices.length > 1) {
        warnings.add('Price inconsistency in variant group ${entry.key}: ${prices.join(', ')}');
      }
    }
    
    return ValidationResult(
      isValid: errors.isEmpty,
      errors: errors,
      warnings: warnings,
    );
  }

  /// Generate variant matrix for display in UI
  static VariantMatrix generateVariantMatrix(List<ProductVariant> variants) {
    if (variants.isEmpty) {
      return VariantMatrix(
        primaryAttribute: '',
        secondaryAttribute: '',
        matrix: {},
        variants: [],
      );
    }

    // Find the two most common attributes to use as matrix axes
    final attributeFrequency = <String, int>{};
    for (final variant in variants) {
      for (final attr in variant.attributes) {
        attributeFrequency[attr.name] = (attributeFrequency[attr.name] ?? 0) + 1;
      }
    }

    final sortedAttributes = attributeFrequency.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final primaryAttribute = sortedAttributes.isNotEmpty ? sortedAttributes[0].key : '';
    final secondaryAttribute = sortedAttributes.length > 1 ? sortedAttributes[1].key : '';

    // Build matrix
    final matrix = <String, Map<String, ProductVariant>>{};
    
    for (final variant in variants) {
      final primaryValue = variant.attributes
          .where((a) => a.name == primaryAttribute)
          .firstOrNull?.value ?? 'Unknown';
      
      final secondaryValue = variant.attributes
          .where((a) => a.name == secondaryAttribute)
          .firstOrNull?.value ?? 'Unknown';

      matrix[primaryValue] ??= {};
      matrix[primaryValue]![secondaryValue] = variant;
    }

    return VariantMatrix(
      primaryAttribute: primaryAttribute,
      secondaryAttribute: secondaryAttribute,
      matrix: matrix,
      variants: variants,
    );
  }

  /// Calculate inventory summary for all variants
  static InventorySummary calculateInventorySummary(List<ProductVariant> variants) {
    int totalQuantity = 0;
    int totalReserved = 0;
    int totalAvailable = 0;
    int lowStockCount = 0;
    int outOfStockCount = 0;
    double totalValue = 0.0;

    for (final variant in variants) {
      final inventory = variant.inventory;
      totalQuantity += inventory.quantity;
      totalReserved += inventory.reservedQuantity;
      totalAvailable += inventory.availableQuantity;
      
      if (inventory.availableQuantity <= 0) {
        outOfStockCount++;
      } else if (inventory.availableQuantity <= inventory.lowStockThreshold) {
        lowStockCount++;
      }
      
      totalValue += inventory.availableQuantity * variant.price;
    }

    return InventorySummary(
      totalQuantity: totalQuantity,
      totalReserved: totalReserved,
      totalAvailable: totalAvailable,
      lowStockCount: lowStockCount,
      outOfStockCount: outOfStockCount,
      totalValue: totalValue,
      averagePrice: variants.isNotEmpty ? totalValue / totalAvailable : 0.0,
    );
  }

  /// Update variant inventory levels
  static ProductVariant updateVariantInventory(
    ProductVariant variant,
    int quantityChange, {
    String? reason,
    String? reference,
  }) {
    final currentInventory = variant.inventory;
    final newQuantity = currentInventory.quantity + quantityChange;
    final newAvailable = newQuantity - currentInventory.reservedQuantity;

    final updatedInventory = currentInventory.copyWith(
      quantity: newQuantity,
      availableQuantity: newAvailable,
      lastUpdated: DateTime.now(),
    );

    logger.i('Updated inventory for variant ${variant.sku}: $quantityChange units, reason: $reason');

    return variant.copyWith(
      inventory: updatedInventory,
      updatedAt: DateTime.now(),
    );
  }

  /// Reserve inventory for orders
  static ProductVariant reserveInventory(
    ProductVariant variant,
    int reserveQuantity, {
    String? orderId,
  }) {
    final currentInventory = variant.inventory;
    
    if (currentInventory.availableQuantity < reserveQuantity) {
      throw InsufficientInventoryException(
        'Insufficient inventory for variant ${variant.sku}. '
        'Available: ${currentInventory.availableQuantity}, Required: $reserveQuantity',
      );
    }

    final newReserved = currentInventory.reservedQuantity + reserveQuantity;
    final newAvailable = currentInventory.quantity - newReserved;

    final updatedInventory = currentInventory.copyWith(
      reservedQuantity: newReserved,
      availableQuantity: newAvailable,
      lastUpdated: DateTime.now(),
    );

    logger.i('Reserved $reserveQuantity units for variant ${variant.sku}, order: $orderId');

    return variant.copyWith(
      inventory: updatedInventory,
      updatedAt: DateTime.now(),
    );
  }

  /// Release reserved inventory
  static ProductVariant releaseInventory(
    ProductVariant variant,
    int releaseQuantity, {
    String? orderId,
  }) {
    final currentInventory = variant.inventory;
    final newReserved = (currentInventory.reservedQuantity - releaseQuantity).clamp(0, currentInventory.quantity);
    final newAvailable = currentInventory.quantity - newReserved;

    final updatedInventory = currentInventory.copyWith(
      reservedQuantity: newReserved,
      availableQuantity: newAvailable,
      lastUpdated: DateTime.now(),
    );

    logger.i('Released $releaseQuantity units for variant ${variant.sku}, order: $orderId');

    return variant.copyWith(
      inventory: updatedInventory,
      updatedAt: DateTime.now(),
    );
  }
}

/// Data classes for product variants

class ProductVariant {
  final String id;
  final String baseProductId;
  final String sku;
  final List<VariantAttributeValue> attributes;
  final double price;
  final double? compareAtPrice;
  final double? costPrice;
  final VariantInventory inventory;
  final bool isActive;
  final int position;
  final double? weight;
  final ProductDimensions? dimensions;
  final List<String> images;
  final Map<String, dynamic> metaData;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const ProductVariant({
    required this.id,
    required this.baseProductId,
    required this.sku,
    required this.attributes,
    required this.price,
    this.compareAtPrice,
    this.costPrice,
    required this.inventory,
    this.isActive = true,
    this.position = 0,
    this.weight,
    this.dimensions,
    this.images = const [],
    this.metaData = const {},
    required this.createdAt,
    this.updatedAt,
  });

  ProductVariant copyWith({
    String? id,
    String? baseProductId,
    String? sku,
    List<VariantAttributeValue>? attributes,
    double? price,
    double? compareAtPrice,
    double? costPrice,
    VariantInventory? inventory,
    bool? isActive,
    int? position,
    double? weight,
    ProductDimensions? dimensions,
    List<String>? images,
    Map<String, dynamic>? metaData,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ProductVariant(
      id: id ?? this.id,
      baseProductId: baseProductId ?? this.baseProductId,
      sku: sku ?? this.sku,
      attributes: attributes ?? this.attributes,
      price: price ?? this.price,
      compareAtPrice: compareAtPrice ?? this.compareAtPrice,
      costPrice: costPrice ?? this.costPrice,
      inventory: inventory ?? this.inventory,
      isActive: isActive ?? this.isActive,
      position: position ?? this.position,
      weight: weight ?? this.weight,
      dimensions: dimensions ?? this.dimensions,
      images: images ?? this.images,
      metaData: metaData ?? this.metaData,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'baseProductId': baseProductId,
      'sku': sku,
      'attributes': attributes.map((a) => a.toJson()).toList(),
      'price': price,
      'compareAtPrice': compareAtPrice,
      'costPrice': costPrice,
      'inventory': inventory.toJson(),
      'isActive': isActive,
      'position': position,
      'weight': weight,
      'dimensions': dimensions?.toJson(),
      'images': images,
      'metaData': metaData,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  factory ProductVariant.fromJson(Map<String, dynamic> json) {
    return ProductVariant(
      id: json['id'],
      baseProductId: json['baseProductId'],
      sku: json['sku'],
      attributes: (json['attributes'] as List)
          .map((a) => VariantAttributeValue.fromJson(a))
          .toList(),
      price: json['price']?.toDouble() ?? 0.0,
      compareAtPrice: json['compareAtPrice']?.toDouble(),
      costPrice: json['costPrice']?.toDouble(),
      inventory: VariantInventory.fromJson(json['inventory']),
      isActive: json['isActive'] ?? true,
      position: json['position'] ?? 0,
      weight: json['weight']?.toDouble(),
      dimensions: json['dimensions'] != null 
          ? ProductDimensions.fromJson(json['dimensions'])
          : null,
      images: List<String>.from(json['images'] ?? []),
      metaData: Map<String, dynamic>.from(json['metaData'] ?? {}),
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt']) : null,
    );
  }

  String getAttributeValue(String attributeName) {
    return attributes
        .where((attr) => attr.name == attributeName)
        .firstOrNull?.value ?? '';
  }

  bool hasAttribute(String attributeName, String value) {
    return attributes.any((attr) => attr.name == attributeName && attr.value == value);
  }
}

class VariantAttribute {
  final String name;
  final String displayName;
  final List<AttributeValue> values;
  final bool isRequired;
  final int sortOrder;
  final AttributeType type;

  const VariantAttribute({
    required this.name,
    required this.displayName,
    required this.values,
    this.isRequired = false,
    this.sortOrder = 0,
    this.type = AttributeType.text,
  });
}

class AttributeValue {
  final String value;
  final String? displayName;
  final int sortOrder;
  final String? hexColor;
  final String? imageUrl;
  final bool isDefault;

  const AttributeValue({
    required this.value,
    this.displayName,
    this.sortOrder = 0,
    this.hexColor,
    this.imageUrl,
    this.isDefault = false,
  });
}

class VariantAttributeValue {
  final String name;
  final String value;
  final String displayName;
  final int sortOrder;
  final String? hexColor;
  final String? imageUrl;

  const VariantAttributeValue({
    required this.name,
    required this.value,
    required this.displayName,
    this.sortOrder = 0,
    this.hexColor,
    this.imageUrl,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'value': value,
      'displayName': displayName,
      'sortOrder': sortOrder,
      'hexColor': hexColor,
      'imageUrl': imageUrl,
    };
  }

  factory VariantAttributeValue.fromJson(Map<String, dynamic> json) {
    return VariantAttributeValue(
      name: json['name'],
      value: json['value'],
      displayName: json['displayName'],
      sortOrder: json['sortOrder'] ?? 0,
      hexColor: json['hexColor'],
      imageUrl: json['imageUrl'],
    );
  }
}

class VariantInventory {
  final int quantity;
  final int reservedQuantity;
  final int availableQuantity;
  final int lowStockThreshold;
  final bool trackQuantity;
  final bool allowBackorders;
  final DateTime? lastUpdated;

  const VariantInventory({
    required this.quantity,
    required this.reservedQuantity,
    required this.availableQuantity,
    required this.lowStockThreshold,
    this.trackQuantity = true,
    this.allowBackorders = false,
    this.lastUpdated,
  });

  VariantInventory copyWith({
    int? quantity,
    int? reservedQuantity,
    int? availableQuantity,
    int? lowStockThreshold,
    bool? trackQuantity,
    bool? allowBackorders,
    DateTime? lastUpdated,
  }) {
    return VariantInventory(
      quantity: quantity ?? this.quantity,
      reservedQuantity: reservedQuantity ?? this.reservedQuantity,
      availableQuantity: availableQuantity ?? this.availableQuantity,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      trackQuantity: trackQuantity ?? this.trackQuantity,
      allowBackorders: allowBackorders ?? this.allowBackorders,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'quantity': quantity,
      'reservedQuantity': reservedQuantity,
      'availableQuantity': availableQuantity,
      'lowStockThreshold': lowStockThreshold,
      'trackQuantity': trackQuantity,
      'allowBackorders': allowBackorders,
      'lastUpdated': lastUpdated?.toIso8601String(),
    };
  }

  factory VariantInventory.fromJson(Map<String, dynamic> json) {
    return VariantInventory(
      quantity: json['quantity'] ?? 0,
      reservedQuantity: json['reservedQuantity'] ?? 0,
      availableQuantity: json['availableQuantity'] ?? 0,
      lowStockThreshold: json['lowStockThreshold'] ?? 5,
      trackQuantity: json['trackQuantity'] ?? true,
      allowBackorders: json['allowBackorders'] ?? false,
      lastUpdated: json['lastUpdated'] != null ? DateTime.parse(json['lastUpdated']) : null,
    );
  }
}

class ProductDimensions {
  final double length;
  final double width;
  final double height;
  final String unit;

  const ProductDimensions({
    required this.length,
    required this.width,
    required this.height,
    this.unit = 'cm',
  });

  Map<String, dynamic> toJson() {
    return {
      'length': length,
      'width': width,
      'height': height,
      'unit': unit,
    };
  }

  factory ProductDimensions.fromJson(Map<String, dynamic> json) {
    return ProductDimensions(
      length: json['length']?.toDouble() ?? 0.0,
      width: json['width']?.toDouble() ?? 0.0,
      height: json['height']?.toDouble() ?? 0.0,
      unit: json['unit'] ?? 'cm',
    );
  }

  static ProductDimensions fromMap(Map<String, dynamic> map) {
    return ProductDimensions.fromJson(map);
  }
}

class PriceModifier {
  final String name;
  final PriceModifierType type;
  final double value;
  final List<ModifierCondition> conditions;

  const PriceModifier({
    required this.name,
    required this.type,
    required this.value,
    required this.conditions,
  });
}

class ModifierCondition {
  final String attributeName;
  final ConditionOperator operator;
  final String value;

  const ModifierCondition({
    required this.attributeName,
    required this.operator,
    required this.value,
  });
}

class ValidationResult {
  final bool isValid;
  final List<String> errors;
  final List<String> warnings;

  const ValidationResult({
    required this.isValid,
    required this.errors,
    required this.warnings,
  });
}

class VariantMatrix {
  final String primaryAttribute;
  final String secondaryAttribute;
  final Map<String, Map<String, ProductVariant>> matrix;
  final List<ProductVariant> variants;

  const VariantMatrix({
    required this.primaryAttribute,
    required this.secondaryAttribute,
    required this.matrix,
    required this.variants,
  });

  List<String> get primaryValues => matrix.keys.toList()..sort();
  
  List<String> get secondaryValues {
    final values = <String>{};
    for (final row in matrix.values) {
      values.addAll(row.keys);
    }
    return values.toList()..sort();
  }

  ProductVariant? getVariant(String primaryValue, String secondaryValue) {
    return matrix[primaryValue]?[secondaryValue];
  }
}

class InventorySummary {
  final int totalQuantity;
  final int totalReserved;
  final int totalAvailable;
  final int lowStockCount;
  final int outOfStockCount;
  final double totalValue;
  final double averagePrice;

  const InventorySummary({
    required this.totalQuantity,
    required this.totalReserved,
    required this.totalAvailable,
    required this.lowStockCount,
    required this.outOfStockCount,
    required this.totalValue,
    required this.averagePrice,
  });
}

// Enums
enum AttributeType { text, color, image, number, boolean }
enum PriceModifierType { fixed, percentage, multiply }
enum ConditionOperator { equals, contains, startsWith }

// Exceptions
class InsufficientInventoryException implements Exception {
  final String message;
  InsufficientInventoryException(this.message);
  
  @override
  String toString() => 'InsufficientInventoryException: $message';
}

// Extensions
extension ListExtensions<T> on List<T> {
  T? get firstOrNull => isEmpty ? null : first;
}