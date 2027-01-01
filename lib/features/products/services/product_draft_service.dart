import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/core/utils/app_logger.dart';
import '../utils/product_draft_storage_key.dart';

/// Manages locally saved product drafts, isolated to the authenticated account.
class ProductDraftService {
  static const int _maxDrafts = 10;

  String? get _currentUserId {
    final auth = Supabase.instance.client.auth;
    if (auth.currentSession == null) return null;
    return auth.currentUser?.id;
  }

  Future<bool> saveDraft(ProductDraft draft) async {
    final userId = _currentUserId;
    if (userId == null) return false;
    try {
      final prefs = await SharedPreferences.getInstance();
      final drafts = await _getAllDraftsForUser(userId);
      final existingIndex = drafts.indexWhere((item) => item.id == draft.id);
      if (existingIndex == -1) {
        drafts.insert(0, draft);
      } else {
        drafts[existingIndex] = draft;
      }
      if (drafts.length > _maxDrafts) {
        drafts.removeRange(_maxDrafts, drafts.length);
      }
      await prefs.setString(
        ProductDraftStorageKey.drafts(userId),
        jsonEncode(drafts.map((item) => item.toJson()).toList()),
      );
      await prefs.setString(
        ProductDraftStorageKey.lastDraft(userId),
        jsonEncode(draft.toJson()),
      );
      return true;
    } catch (e, stackTrace) {
      AppLogger.error('Error saving draft', e, stackTrace);
      return false;
    }
  }

  Future<List<ProductDraft>> getAllDrafts() async {
    final userId = _currentUserId;
    if (userId == null) return [];
    return _getAllDraftsForUser(userId);
  }

  Future<List<ProductDraft>> _getAllDraftsForUser(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final draftsJson = prefs.getString(ProductDraftStorageKey.drafts(userId));
      if (draftsJson == null) return [];
      final decoded = jsonDecode(draftsJson);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map((json) => ProductDraft.fromJson(Map<String, dynamic>.from(json)))
          .toList();
    } catch (e, stackTrace) {
      AppLogger.error('Error loading drafts', e, stackTrace);
      return [];
    }
  }

  Future<ProductDraft?> getDraft(String id) async {
    final drafts = await getAllDrafts();
    for (final draft in drafts) {
      if (draft.id == id) return draft;
    }
    return null;
  }

  Future<ProductDraft?> getLastDraft() async {
    final userId = _currentUserId;
    if (userId == null) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final draftJson = prefs.getString(ProductDraftStorageKey.lastDraft(userId));
      if (draftJson == null) return null;
      final decoded = jsonDecode(draftJson);
      if (decoded is! Map) return null;
      return ProductDraft.fromJson(Map<String, dynamic>.from(decoded));
    } catch (e, stackTrace) {
      AppLogger.error('Error loading last draft', e, stackTrace);
      return null;
    }
  }

  Future<bool> deleteDraft(String id) async {
    final userId = _currentUserId;
    if (userId == null) return false;
    try {
      final drafts = await _getAllDraftsForUser(userId);
      drafts.removeWhere((draft) => draft.id == id);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        ProductDraftStorageKey.drafts(userId),
        jsonEncode(drafts.map((draft) => draft.toJson()).toList()),
      );
      final lastDraftJson = prefs.getString(ProductDraftStorageKey.lastDraft(userId));
      if (lastDraftJson != null) {
        final decoded = jsonDecode(lastDraftJson);
        if (decoded is Map && decoded['id'] == id) {
          await prefs.remove(ProductDraftStorageKey.lastDraft(userId));
        }
      }
      return true;
    } catch (e, stackTrace) {
      AppLogger.error('Error deleting draft', e, stackTrace);
      return false;
    }
  }

  Future<bool> clearAllDrafts() async {
    final userId = _currentUserId;
    if (userId == null) return false;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(ProductDraftStorageKey.drafts(userId));
      await prefs.remove(ProductDraftStorageKey.lastDraft(userId));
      return true;
    } catch (e, stackTrace) {
      AppLogger.error('Error clearing drafts', e, stackTrace);
      return false;
    }
  }

  Future<bool> hasRecentDraft() async {
    final lastDraft = await getLastDraft();
    if (lastDraft == null) return false;
    return DateTime.now().difference(lastDraft.updatedAt).inHours < 24;
  }
}

/// Product draft model
class ProductDraft {
  final String id;
  final String name;
  final String description;
  final List<String> specifications;
  final String? price;
  final String? brand;
  final String? manufacturer;
  final String? sku;
  final String? stock;
  final String availabilityStatus;
  final String? discount;
  final String pricingStrategy;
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
    this.specifications = const [],
    this.price,
    this.brand,
    this.manufacturer,
    this.sku,
    this.stock,
    this.availabilityStatus = 'available',
    this.discount,
    this.pricingStrategy = 'fixed',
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
      'specifications': specifications,
      'price': price,
      'brand': brand,
      'manufacturer': manufacturer,
      'sku': sku,
      'stock': stock,
      'availabilityStatus': availabilityStatus,
      'discount': discount,
      'pricingStrategy': pricingStrategy,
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
      specifications: (json['specifications'] as List<dynamic>?)?.map((v) => v.toString()).toList() ?? [],
      price: json['price'] as String?,
      brand: json['brand'] as String?,
      manufacturer: json['manufacturer'] as String?,
      sku: json['sku'] as String?,
      stock: json['stock'] as String?,
      availabilityStatus: json['availabilityStatus'] as String? ?? 'available',
      discount: json['discount'] as String?,
      pricingStrategy: json['pricingStrategy'] as String? ?? 'fixed',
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
    List<String>? specifications,
    String? price,
    String? brand,
    String? manufacturer,
    String? sku,
    String? stock,
    String? availabilityStatus,
    String? discount,
    String? pricingStrategy,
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
      specifications: specifications ?? this.specifications,
      price: price ?? this.price,
      brand: brand ?? this.brand,
      manufacturer: manufacturer ?? this.manufacturer,
      sku: sku ?? this.sku,
      stock: stock ?? this.stock,
      availabilityStatus: availabilityStatus ?? this.availabilityStatus,
      discount: discount ?? this.discount,
      pricingStrategy: pricingStrategy ?? this.pricingStrategy,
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
