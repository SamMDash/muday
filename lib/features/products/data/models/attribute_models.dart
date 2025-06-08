/// Advanced attribute models for the new attribute management system
/// These models support server-managed attributes with rich metadata

class AttributeDefinition {
  final String id;
  final String name;
  final AttributeType type;
  final String category;
  final List<AttributeValue> values;
  final bool isRequired;
  final bool allowMultiSelect;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  AttributeDefinition({
    required this.id,
    required this.name,
    required this.type,
    required this.category,
    required this.values,
    this.isRequired = false,
    this.allowMultiSelect = true,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  factory AttributeDefinition.fromJson(Map<String, dynamic> json) {
    return AttributeDefinition(
      id: json['id'],
      name: json['name'],
      type: AttributeType.values.firstWhere(
        (t) => t.toString().split('.').last == json['type'],
        orElse: () => AttributeType.text,
      ),
      category: json['category'] ?? 'all',
      values: (json['values'] as List<dynamic>)
          .map((v) => AttributeValue.fromJson(v))
          .toList(),
      isRequired: json['isRequired'] ?? false,
      allowMultiSelect: json['allowMultiSelect'] ?? true,
      isActive: json['isActive'] ?? true,
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt']) : null,
      updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt']) : null,
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type.toString().split('.').last,
      'category': category,
      'values': values.map((v) => v.toJson()).toList(),
      'isRequired': isRequired,
      'allowMultiSelect': allowMultiSelect,
      'isActive': isActive,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }
}

class AttributeValue {
  final String id;
  final String value;
  final String displayName;
  final String? hexCode; // For colors
  final String? imageUrl; // For visual attributes
  final Map<String, dynamic>? metadata; // Additional properties
  final int sortOrder;
  final bool isActive;

  AttributeValue({
    required this.id,
    required this.value,
    required this.displayName,
    this.hexCode,
    this.imageUrl,
    this.metadata,
    this.sortOrder = 0,
    this.isActive = true,
  });

  factory AttributeValue.fromJson(Map<String, dynamic> json) {
    return AttributeValue(
      id: json['id'],
      value: json['value'],
      displayName: json['displayName'],
      hexCode: json['hexCode'],
      imageUrl: json['imageUrl'],
      metadata: json['metadata'],
      sortOrder: json['sortOrder'] ?? 0,
      isActive: json['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'value': value,
      'displayName': displayName,
      'hexCode': hexCode,
      'imageUrl': imageUrl,
      'metadata': metadata,
      'sortOrder': sortOrder,
      'isActive': isActive,
    };
  }
}

enum AttributeType {
  color,
  size,
  material,
  style,
  occasion,
  fit,
  pattern,
  texture,
  text,
  number,
  boolean,
}

/// Color-specific attribute model with rich color data
class ColorAttribute extends AttributeValue {
  final String colorFamily;
  final double brightness;
  final double saturation;
  final List<String> complementaryColors;

  ColorAttribute({
    required String id,
    required String value,
    required String displayName,
    required String hexCode,
    required this.colorFamily,
    this.brightness = 0.5,
    this.saturation = 0.5,
    this.complementaryColors = const [],
    String? imageUrl,
    Map<String, dynamic>? metadata,
    int sortOrder = 0,
    bool isActive = true,
  }) : super(
          id: id,
          value: value,
          displayName: displayName,
          hexCode: hexCode,
          imageUrl: imageUrl,
          metadata: metadata,
          sortOrder: sortOrder,
          isActive: isActive,
        );

  factory ColorAttribute.fromJson(Map<String, dynamic> json) {
    return ColorAttribute(
      id: json['id'],
      value: json['value'],
      displayName: json['displayName'],
      hexCode: json['hexCode'],
      colorFamily: json['colorFamily'] ?? 'neutral',
      brightness: (json['brightness'] ?? 0.5).toDouble(),
      saturation: (json['saturation'] ?? 0.5).toDouble(),
      complementaryColors: List<String>.from(json['complementaryColors'] ?? []),
      imageUrl: json['imageUrl'],
      metadata: json['metadata'],
      sortOrder: json['sortOrder'] ?? 0,
      isActive: json['isActive'] ?? true,
    );
  }

  @override
  Map<String, dynamic> toJson() {
    final json = super.toJson();
    json.addAll({
      'colorFamily': colorFamily,
      'brightness': brightness,
      'saturation': saturation,
      'complementaryColors': complementaryColors,
    });
    return json;
  }
}

/// Size-specific attribute model with measurements
class SizeAttribute extends AttributeValue {
  final Map<String, double> measurements; // chest, waist, length, etc.
  final String? sizeChart; // Reference to size chart
  final List<String> internationalSizes; // US, EU, UK equivalents

  SizeAttribute({
    required String id,
    required String value,
    required String displayName,
    this.measurements = const {},
    this.sizeChart,
    this.internationalSizes = const [],
    String? imageUrl,
    Map<String, dynamic>? metadata,
    int sortOrder = 0,
    bool isActive = true,
  }) : super(
          id: id,
          value: value,
          displayName: displayName,
          imageUrl: imageUrl,
          metadata: metadata,
          sortOrder: sortOrder,
          isActive: isActive,
        );

  factory SizeAttribute.fromJson(Map<String, dynamic> json) {
    return SizeAttribute(
      id: json['id'],
      value: json['value'],
      displayName: json['displayName'],
      measurements: Map<String, double>.from(
        json['measurements']?.map((k, v) => MapEntry(k, v.toDouble())) ?? {},
      ),
      sizeChart: json['sizeChart'],
      internationalSizes: List<String>.from(json['internationalSizes'] ?? []),
      imageUrl: json['imageUrl'],
      metadata: json['metadata'],
      sortOrder: json['sortOrder'] ?? 0,
      isActive: json['isActive'] ?? true,
    );
  }

  @override
  Map<String, dynamic> toJson() {
    final json = super.toJson();
    json.addAll({
      'measurements': measurements,
      'sizeChart': sizeChart,
      'internationalSizes': internationalSizes,
    });
    return json;
  }
}

/// Product attribute selection model
class ProductAttribute {
  final String attributeId;
  final AttributeType type;
  final List<String> selectedValueIds;
  final Map<String, dynamic>? customData;

  ProductAttribute({
    required this.attributeId,
    required this.type,
    required this.selectedValueIds,
    this.customData,
  });

  factory ProductAttribute.fromJson(Map<String, dynamic> json) {
    return ProductAttribute(
      attributeId: json['attributeId'],
      type: AttributeType.values.firstWhere(
        (t) => t.toString().split('.').last == json['type'],
        orElse: () => AttributeType.text,
      ),
      selectedValueIds: List<String>.from(json['selectedValueIds']),
      customData: json['customData'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'attributeId': attributeId,
      'type': type.toString().split('.').last,
      'selectedValueIds': selectedValueIds,
      'customData': customData,
    };
  }
}

/// Product variant model for handling combinations of attributes
class ProductVariant {
  final String id;
  final String productId;
  final String sku;
  final Map<String, String> attributes; // attributeType: valueId
  final List<String> images; // Variant-specific images
  final int stock;
  final double? priceAdjustment; // Additional cost/discount for this variant
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  ProductVariant({
    required this.id,
    required this.productId,
    required this.sku,
    required this.attributes,
    this.images = const [],
    this.stock = 0,
    this.priceAdjustment,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ProductVariant.fromJson(Map<String, dynamic> json) {
    return ProductVariant(
      id: json['id'],
      productId: json['productId'],
      sku: json['sku'],
      attributes: Map<String, String>.from(json['attributes']),
      images: List<String>.from(json['images'] ?? []),
      stock: json['stock'] ?? 0,
      priceAdjustment: json['priceAdjustment']?.toDouble(),
      isActive: json['isActive'] ?? true,
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'productId': productId,
      'sku': sku,
      'attributes': attributes,
      'images': images,
      'stock': stock,
      'priceAdjustment': priceAdjustment,
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// Get attribute value for a specific type
  String? getAttributeValue(String attributeType) {
    return attributes[attributeType];
  }

  /// Check if variant has specific attribute combination
  bool hasAttributes(Map<String, String> requiredAttributes) {
    return requiredAttributes.entries.every(
      (entry) => attributes[entry.key] == entry.value,
    );
  }
}
