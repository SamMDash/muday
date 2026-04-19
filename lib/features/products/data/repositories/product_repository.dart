import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:zemen/core/services/database/database_service.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/core/utils/app_logger.dart';

class ProductRepository {
  final DatabaseService _dbService = DatabaseService.instance;

  /// Syncs an incoming list of products into the local SQLite database.
  Future<void> syncProducts(List<Product> products) async {
    if (kIsWeb) return;
    
    try {
      await _dbService.saveProducts(products);
    } catch (e) {
      AppLogger.warning('Skipping product offline sync: $e');
    }
  }

  /// Watch all local products in real-time.
  Future<Stream<List<Product>>> watchProducts() async {
    if (kIsWeb) return Stream.value([]);
    
    try {
      return Stream.fromFuture(_dbService.getOfflineProducts());
    } catch (e) {
      return Stream.value([]);
    }
  }
  
  /// Get cached products directly.
  Future<List<Product>> getCachedProducts() async {
    if (kIsWeb) return [];
    
    try {
      return await _dbService.getOfflineProducts();
    } catch (e) {
      return [];
    }
  }
}
