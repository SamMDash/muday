/// Advanced attribute models for the new attribute management system
/// These models support server-managed attributes with rich metadata
library;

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
      id: json['id'] ?? json['_id'] ?? '',
      name: json['name'] ?? '',
      type: AttributeType.values.firstWhere(
        (t) => t.toString().split('.').last == (json['type'] ?? 'text'),
        orElse: () => AttributeType.text,
      ),
      category: json['category'] ?? 'all',
      values:
          (json['values'] as List<dynamic>?)
              ?.map((v) => AttributeValue.fromJson(v as Map<String, dynamic>))
              .toList() ??
          [],
      isRequired: (json['isRequired'] ?? json['is_required']) ?? false,
      allowMultiSelect: (json['allowMultiSelect'] ?? json['allow_multi_select']) ?? true,
      isActive: (json['isActive'] ?? json['is_active']) ?? true,
      createdAt:
          (json['createdAt'] ?? json['created_at']) != null ? DateTime.parse((json['createdAt'] ?? json['created_at']).toString()) : null,
      updatedAt:
          (json['updatedAt'] ?? json['updated_at']) != null ? DateTime.parse((json['updatedAt'] ?? json['updated_at']).toString()) : null,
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
      id: json['id'] ?? json['_id'] ?? '',
      value: json['value'] ?? '',
      displayName: json['displayName'] ?? json['display_name'] ?? json['value'] ?? '',
      hexCode: json['hexCode'] ?? json['hex_code'],
      imageUrl: json['imageUrl'] ?? json['image_url'],
      metadata: json['metadata'] as Map<String, dynamic>?,
      sortOrder: (json['sortOrder'] ?? json['sort_order']) ?? 0,
      isActive: (json['isActive'] ?? json['is_active']) ?? true,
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
    required super.id,
    required super.value,
    required super.displayName,
    required String super.hexCode,
    required this.colorFamily,
    this.brightness = 0.5,
    this.saturation = 0.5,
    this.complementaryColors = const [],
    super.imageUrl,
    super.metadata,
    super.sortOrder,
    super.isActive,
  });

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
    required super.id,
    required super.value,
    required super.displayName,
    this.measurements = const {},
    this.sizeChart,
    this.internationalSizes = const [],
    super.imageUrl,
    super.metadata,
    super.sortOrder,
    super.isActive,
  });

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
