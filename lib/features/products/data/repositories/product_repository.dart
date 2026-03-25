import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:isar/isar.dart';
import 'package:zemen/core/services/database/local_database_service.dart';
import 'package:zemen/features/products/data/models/local_product.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/core/utils/app_logger.dart';

extension LocalProductMapping on LocalProduct {
  Product toProduct() {
    return Product(
      id: remoteId,
      name: name,
      description: description,
      price: price,
      currency: currency,
      category: category,
      brand: brand,
      manufacturer: manufacturer,
      pricingStrategy: pricingStrategy,
      images: images,
      countInStock: countInStock,
      rating: rating,
      numReviews: numReviews,
      tags: tags,
      discount: discount,
      thumbnailUrl: thumbnailUrl,
      isNewArrival: isNewArrival,
      isBestseller: isBestseller,
      isOnSale: isOnSale,
      status: status,
      sellerId: sellerId,
      sellerName: sellerName,
      isVerifiedSeller: isVerifiedSeller,
      reviews: [], // Detailed reviews can still remain online-fetch only or cache separately
      originalPrice: price, // Recompute original price logic or store exactly
    );
  }
}

extension ProductToLocalMapping on Product {
  LocalProduct toLocalProduct() {
    final local = LocalProduct()
      ..remoteId = id
      ..name = name
      ..description = description
      ..price = price
      ..currency = currency
      ..category = category
      ..brand = brand
      ..manufacturer = manufacturer
      ..pricingStrategy = pricingStrategy
      ..images = images
      ..countInStock = countInStock
      ..rating = rating
      ..numReviews = numReviews
      ..tags = tags
      ..discount = discount
      ..thumbnailUrl = thumbnailUrl
      ..isNewArrival = isNewArrival
      ..isBestseller = isBestseller
      ..isOnSale = isOnSale
      ..status = status
      ..sellerId = sellerId
      ..sellerName = sellerName
      ..isVerifiedSeller = isVerifiedSeller
      ..lastUpdated = DateTime.now();
    return local;
  }
}

class ProductRepository {
  final LocalDatabaseService _dbService = LocalDatabaseService.instance;

  /// Syncs an incoming list of products into the local Isar database
  Future<void> syncProducts(List<Product> products) async {
    if (kIsWeb) return;
    
    try {
      final isar = await _dbService.database;
      await isar.writeTxn(() async {
        for (var product in products) {
          final localProduct = product.toLocalProduct();
          await isar.localProducts.putByRemoteId(localProduct);
        }
      });
    } catch (e) {
      AppLogger.warning('Skipping product offline sync: $e');
    }
  }

  /// Watch all local products in real-time
  Future<Stream<List<Product>>> watchProducts() async {
    if (kIsWeb) return Stream.value([]);
    
    try {
      final isar = await _dbService.database;
      final stream = isar.localProducts.where().build().watch(fireImmediately: true);
      
      return stream.map((localList) {
        return localList.map((p) => p.toProduct()).toList();
      });
    } catch (e) {
      return Stream.value([]);
    }
  }
  
  /// Get cached products directly
  Future<List<Product>> getCachedProducts() async {
    if (kIsWeb) return [];
    
    try {
      final isar = await _dbService.database;
      final locals = await isar.localProducts.where().findAll();
      return locals.map((l) => l.toProduct()).toList();
    } catch (e) {
      return [];
    }
  }
}
