import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/core/utils/app_logger.dart';

/// Service for managing product drafts with local storage
class ProductDraftService {
  static const String _draftKey = 'product_drafts';
  static const String _lastDraftKey = 'last_product_draft';
  static const int _maxDrafts = 10; // Maximum number of drafts to keep

  /// Save a draft to local storage
  Future<bool> saveDraft(ProductDraft draft) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Get existing drafts
      final drafts = await getAllDrafts();

      // Add or update draft
      final existingIndex = drafts.indexWhere((d) => d.id == draft.id);
      if (existingIndex != -1) {
        drafts[existingIndex] = draft;
      } else {
        drafts.insert(0, draft); // Add to beginning
      }

      // Keep only max number of drafts
      if (drafts.length > _maxDrafts) {
        drafts.removeRange(_maxDrafts, drafts.length);
      }

      // Save to shared preferences
      final draftJsonList = drafts.map((d) => d.toJson()).toList();
      await prefs.setString(_draftKey, jsonEncode(draftJsonList));

      // Save as last draft for auto-recovery
      await prefs.setString(_lastDraftKey, jsonEncode(draft.toJson()));

      return true;
    } catch (e, stackTrace) {
      AppLogger.error('Error saving draft', e, stackTrace);
      return false;
    }
  }

  /// Get all saved drafts
  Future<List<ProductDraft>> getAllDrafts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final draftsJson = prefs.getString(_draftKey);

      if (draftsJson == null) return [];

      final List<dynamic> draftList = jsonDecode(draftsJson);
      return draftList
          .map((json) => ProductDraft.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e, stackTrace) {
      AppLogger.error('Error loading drafts', e, stackTrace);
      return [];
    }
  }

  /// Get a specific draft by ID
  Future<ProductDraft?> getDraft(String id) async {
    final drafts = await getAllDrafts();
    try {
      return drafts.firstWhere((d) => d.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Get the last auto-saved draft
  Future<ProductDraft?> getLastDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final draftJson = prefs.getString(_lastDraftKey);

      if (draftJson == null) return null;

      return ProductDraft.fromJson(jsonDecode(draftJson));
    } catch (e, stackTrace) {
      AppLogger.error('Error loading last draft', e, stackTrace);
      return null;
    }
  }

  /// Delete a draft
  Future<bool> deleteDraft(String id) async {
    try {
      final drafts = await getAllDrafts();
      drafts.removeWhere((d) => d.id == id);

      final prefs = await SharedPreferences.getInstance();
      final draftJsonList = drafts.map((d) => d.toJson()).toList();
      await prefs.setString(_draftKey, jsonEncode(draftJsonList));

      return true;
    } catch (e, stackTrace) {
      AppLogger.error('Error deleting draft', e, stackTrace);
      return false;
    }
  }

  /// Clear all drafts
  Future<bool> clearAllDrafts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_draftKey);
      await prefs.remove(_lastDraftKey);
      return true;
    } catch (e, stackTrace) {
      AppLogger.error('Error clearing drafts', e, stackTrace);
      return false;
    }
  }

  /// Check if there's a recent auto-save (within last 24 hours)
  Future<bool> hasRecentDraft() async {
    final lastDraft = await getLastDraft();
    if (lastDraft == null) return false;

    final now = DateTime.now();
    final draftAge = now.difference(lastDraft.updatedAt);

    return draftAge.inHours < 24; // Draft is less than 24 hours old
  }
}

/// Product draft model
class ProductDraft {
  final String id;
  final String name;
  final String description;
  final String? price;
  final String? brand;
  final String? manufacturer;
  final String? modelNumber;
  final String? sku;
  final String? warranty;
  final String? originCountry;
  final String? stock;
  final String? discount;
  final String condition;
  final bool isDigitalProduct;
  final bool requiresShipping;
  final bool isTaxable;
  final bool isNewArrival;
  final bool isBestseller;
  final bool isOnSale;
  final List<Map<String, dynamic>> variants;
  final Map<String, dynamic>? pricing;
  final DateTime createdAt;
  final DateTime updatedAt;
  final double completionPercentage;

  ProductDraft({
    required this.id,
    required this.name,
    required this.description,
    this.price,
    this.brand,
    this.manufacturer,
    this.modelNumber,
    this.sku,
    this.warranty,
    this.originCountry,
    this.stock,
    this.discount,
    this.condition = 'new',
    this.isDigitalProduct = false,
    this.requiresShipping = true,
    this.isTaxable = true,
    this.isNewArrival = true,
    this.isBestseller = false,
    this.isOnSale = false,
    this.variants = const [],
    this.pricing,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.completionPercentage = 0.0,
  }) : createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'price': price,
      'brand': brand,
      'manufacturer': manufacturer,
      'modelNumber': modelNumber,
      'sku': sku,
      'warranty': warranty,
      'originCountry': originCountry,
      'stock': stock,
      'discount': discount,
      'condition': condition,
      'isDigitalProduct': isDigitalProduct,
      'requiresShipping': requiresShipping,
      'isTaxable': isTaxable,
      'isNewArrival': isNewArrival,
      'isBestseller': isBestseller,
      'isOnSale': isOnSale,
      'variants': variants,
      'pricing': pricing,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'completionPercentage': completionPercentage,
    };
  }

  factory ProductDraft.fromJson(Map<String, dynamic> json) {
    return ProductDraft(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      price: json['price'] as String?,
      brand: json['brand'] as String?,
      manufacturer: json['manufacturer'] as String?,
      modelNumber: json['modelNumber'] as String?,
      sku: json['sku'] as String?,
      warranty: json['warranty'] as String?,
      originCountry: json['originCountry'] as String?,
      stock: json['stock'] as String?,
      discount: json['discount'] as String?,
      condition: json['condition'] as String? ?? 'new',
      isDigitalProduct: json['isDigitalProduct'] as bool? ?? false,
      requiresShipping: json['requiresShipping'] as bool? ?? true,
      isTaxable: json['isTaxable'] as bool? ?? true,
      isNewArrival: json['isNewArrival'] as bool? ?? true,
      isBestseller: json['isBestseller'] as bool? ?? false,
      isOnSale: json['isOnSale'] as bool? ?? false,
      variants:
          (json['variants'] as List<dynamic>?)
              ?.map((v) => v as Map<String, dynamic>)
              .toList() ??
          [],
      pricing: json['pricing'] as Map<String, dynamic>?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      completionPercentage:
          (json['completionPercentage'] as num?)?.toDouble() ?? 0.0,
    );
  }

  ProductDraft copyWith({
    String? name,
    String? description,
    String? price,
    String? brand,
    String? manufacturer,
    String? modelNumber,
    String? sku,
    String? warranty,
    String? originCountry,
    String? stock,
    String? discount,
    String? condition,
    bool? isDigitalProduct,
    bool? requiresShipping,
    bool? isTaxable,
    bool? isNewArrival,
    bool? isBestseller,
    bool? isOnSale,
    List<Map<String, dynamic>>? variants,
    Map<String, dynamic>? pricing,
    DateTime? updatedAt,
    double? completionPercentage,
  }) {
    return ProductDraft(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      brand: brand ?? this.brand,
      manufacturer: manufacturer ?? this.manufacturer,
      modelNumber: modelNumber ?? this.modelNumber,
      sku: sku ?? this.sku,
      warranty: warranty ?? this.warranty,
      originCountry: originCountry ?? this.originCountry,
      stock: stock ?? this.stock,
      discount: discount ?? this.discount,
      condition: condition ?? this.condition,
      isDigitalProduct: isDigitalProduct ?? this.isDigitalProduct,
      requiresShipping: requiresShipping ?? this.requiresShipping,
      isTaxable: isTaxable ?? this.isTaxable,
      isNewArrival: isNewArrival ?? this.isNewArrival,
      isBestseller: isBestseller ?? this.isBestseller,
      isOnSale: isOnSale ?? this.isOnSale,
      variants: variants ?? this.variants,
      pricing: pricing ?? this.pricing,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
      completionPercentage: completionPercentage ?? this.completionPercentage,
    );
  }
}
