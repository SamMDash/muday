import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as path;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/services/product_service.dart';

/// Service for managing offline data storage and synchronization
class OfflineStorageService {
  static const String dbName = 'zemen_offline.db';
  static const int dbVersion = 1;
  
  /// Singleton instance
  static OfflineStorageService? _instance;
  
  /// Database instance
  Database? _database;
  
  /// Product service for API interactions
  final ProductService _productService;
  
  /// Connectivity instance for network monitoring
  final Connectivity _connectivity;
  
  /// Constructor
  OfflineStorageService._({
    ProductService? productService,
    Connectivity? connectivity,
  }) : 
    _productService = productService ?? ProductService(),
    _connectivity = connectivity ?? Connectivity();

  /// Get singleton instance of the service
  static Future<OfflineStorageService> getInstance() async {
    if (_instance == null) {
      _instance = OfflineStorageService._();
      await _instance!._initDatabase();
    }
    return _instance!;
  }

  /// Constructor for use in dependency injection
  OfflineStorageService({
    ProductService? productService,
    Connectivity? connectivity,
  }) : 
    _productService = productService ?? ProductService(),
    _connectivity = connectivity ?? Connectivity() {
    _initDatabase();
  }
  
  /// Initialize the SQLite database
  Future<void> _initDatabase() async {
    if (_database != null) return;
    
    try {
      final documentsDirectory = await getApplicationDocumentsDirectory();
      final dbPath = path.join(documentsDirectory.path, dbName);
      
      _database = await openDatabase(
        dbPath,
        version: dbVersion,
        onCreate: (db, version) async {
          // Create products table
          await db.execute('''
            CREATE TABLE products(
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              brand TEXT NOT NULL,
              category TEXT NOT NULL,
              description TEXT NOT NULL,
              price REAL NOT NULL,
              discount REAL,
              rating REAL NOT NULL,
              numReviews INTEGER NOT NULL,
              countInStock INTEGER NOT NULL,
              imageUrl TEXT NOT NULL,
              thumbnailUrl TEXT,
              isFeatured INTEGER,
              color TEXT,
              data TEXT NOT NULL,
              lastUpdated INTEGER NOT NULL
            )
          ''');
          
          // Create categories table
          await db.execute('''
            CREATE TABLE categories(
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              description TEXT,
              imageUrl TEXT,
              data TEXT NOT NULL,
              lastUpdated INTEGER NOT NULL
            )
          ''');
          
          // Create sync_queue table for pending changes
          await db.execute('''
            CREATE TABLE sync_queue(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              entityType TEXT NOT NULL,
              entityId TEXT NOT NULL,
              operation TEXT NOT NULL,
              data TEXT NOT NULL,
              createdAt INTEGER NOT NULL
            )
          ''');

          // Add key-value store table for general data storage
          await db.execute('''
            CREATE TABLE key_value_store(
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL,
              lastUpdated INTEGER NOT NULL
            )
          ''');
        },
      );
      
      // Setup connectivity monitoring for auto-sync
      _connectivity.onConnectivityChanged.listen(_handleConnectivityChange);
      
    } catch (e) {
      debugPrint('Database initialization error: $e');
    }
  }
  
  /// Handle connectivity changes
  Future<void> _handleConnectivityChange(ConnectivityResult result) async {
    if (result == ConnectivityResult.mobile || result == ConnectivityResult.wifi) {
      // Trigger sync when connection is available
      syncPendingChanges();
    }
  }
  
  /// Save products to local database for offline access
  Future<void> saveProductsOffline(List<Product> products) async {
    final db = _database;
    if (db == null) return;
    
    final batch = db.batch();
    final now = DateTime.now().millisecondsSinceEpoch;
    
    for (final product in products) {
      batch.insert(
        'products',
        {
          'id': product.id,
          'name': product.name,
          'brand': product.brand,
          'category': product.category,
          'description': product.description,
          'price': product.price,
          'discount': product.discount,
          'rating': product.rating,
          'numReviews': product.numReviews,
          'countInStock': product.countInStock,
          'imageUrl': product.imageUrl,
          'thumbnailUrl': product.thumbnailUrl,
          'isFeatured': product.isFeatured ? 1 : 0,
          'color': jsonEncode(product.color),
          'data': jsonEncode(product.toJson()),
          'lastUpdated': now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    
    await batch.commit(noResult: true);
  }
  
  /// Get products from local database
  Future<List<Product>> getOfflineProducts({String? categoryId, int limit = 50}) async {
    final db = _database;
    if (db == null) return [];
    
    try {
      List<Map<String, dynamic>> results;
      
      if (categoryId != null) {
        results = await db.query(
          'products',
          where: 'category = ?',
          whereArgs: [categoryId],
          orderBy: 'lastUpdated DESC',
          limit: limit,
        );
      } else {
        results = await db.query(
          'products',
          orderBy: 'lastUpdated DESC',
          limit: limit,
        );
      }
      
      return results.map((data) {
        final productData = jsonDecode(data['data']) as Map<String, dynamic>;
        return Product.fromJson(productData);
      }).toList();
      
    } catch (e) {
      debugPrint('Error getting offline products: $e');
      return [];
    }
  }
  
  /// Get a single product from local database
  Future<Product?> getOfflineProduct(String productId) async {
    final db = _database;
    if (db == null) return null;
    
    try {
      final results = await db.query(
        'products',
        where: 'id = ?',
        whereArgs: [productId],
      );
      
      if (results.isEmpty) {
        return null;
      }
      
      final productData = jsonDecode(results.first['data'] as String) as Map<String, dynamic>;
      return Product.fromJson(productData);
      
    } catch (e) {
      debugPrint('Error getting offline product: $e');
      return null;
    }
  }
  
  /// Check if we have internet connection
  Future<bool> isOnline() async {
    final result = await _connectivity.checkConnectivity();
    return result == ConnectivityResult.mobile || result == ConnectivityResult.wifi;
  }
  
  /// Try to get product - first from offline storage, then from API if online
  Future<Product?> getProduct(String productId) async {
    // Try to get from local database first
    Product? product = await getOfflineProduct(productId);
    
    // If online and product not found or stale, try from API
    if (await isOnline()) {
      try {
        final onlineProduct = await _productService.fetchProductById(productId);
        
        // Save to offline storage
        saveProductsOffline([onlineProduct]);
        
        return onlineProduct;
      } catch (e) {
        // Return offline product if API fails
        return product;
      }
    }
    
    return product;
  }
  
  /// Get products with fallback to offline if needed
  Future<List<Product>> getProducts({
    String? categoryId,
    int page = 1,
    int limit = 20,
  }) async {
    // If online, try to get from API and update local cache
    if (await isOnline()) {
      try {
        List<Product> products;
        
        if (categoryId != null) {
          products = await _productService.fetchProductsByCategory(categoryId, page: page, limit: limit);
        } else {
          final result = await _productService.fetchProducts(page: page, limit: limit);
          final List<dynamic> productsJson = result['products'];
          products = productsJson.map((json) => Product.fromJson(json)).toList();
        }
        
        // Save to offline storage
        saveProductsOffline(products);
        
        return products;
        
      } catch (e) {
        debugPrint('Error fetching products online: $e');
        // Fall back to offline if API fails
        return getOfflineProducts(categoryId: categoryId, limit: limit);
      }
    }
    
    // If offline, get from local database
    return getOfflineProducts(categoryId: categoryId, limit: limit);
  }
  
  /// Add pending change to sync queue
  Future<void> addToSyncQueue({
    required String entityType,
    required String entityId,
    required String operation,
    required Map<String, dynamic> data,
  }) async {
    final db = _database;
    if (db == null) return;
    
    await db.insert(
      'sync_queue',
      {
        'entityType': entityType,
        'entityId': entityId,
        'operation': operation,
        'data': jsonEncode(data),
        'createdAt': DateTime.now().millisecondsSinceEpoch,
      },
    );
    
    // Try to sync immediately if online
    if (await isOnline()) {
      syncPendingChanges();
    }
  }
  
  /// Sync pending changes to the server
  Future<void> syncPendingChanges() async {
    final db = _database;
    if (db == null) return;
    
    // Check if we're online
    if (!await isOnline()) return;
    
    try {
      // Get pending changes from the queue
      final pendingChanges = await db.query(
        'sync_queue',
        orderBy: 'createdAt ASC',
      );
      
      for (final change in pendingChanges) {
        final entityType = change['entityType'] as String;
        final entityId = change['entityId'] as String;
        final operation = change['operation'] as String;
        final data = jsonDecode(change['data'] as String);
        
        bool syncSuccessful = false;
        
        // Process based on entity type and operation
        switch (entityType) {
          case 'cart':
            syncSuccessful = await _syncCartChange(entityId, operation, data);
            break;
          case 'wishlist':
            syncSuccessful = await _syncWishlistChange(entityId, operation, data);
            break;
          // Add more entity types as needed
        }
        
        // Remove from queue if sync was successful
        if (syncSuccessful) {
          await db.delete(
            'sync_queue',
            where: 'id = ?',
            whereArgs: [change['id']],
          );
        }
      }
    } catch (e) {
      debugPrint('Error syncing pending changes: $e');
    }
  }
  
  // Helper methods for syncing different entity types
  
  Future<bool> _syncCartChange(String productId, String operation, Map<String, dynamic> data) async {
    // Implementation would depend on your cart service
    // This is a placeholder
    return true;
  }
  
  Future<bool> _syncWishlistChange(String productId, String operation, Map<String, dynamic> data) async {
    // Implementation would depend on your wishlist service
    // This is a placeholder
    return true;
  }
  
  /// Execute a raw SQL query
  Future<void> executeQuery(String sql) async {
    final db = _database;
    if (db == null) return;
    
    try {
      await db.execute(sql);
    } catch (e) {
      debugPrint('Error executing SQL query: $e');
    }
  }
  
  /// Execute database insert
  Future<int> insert(String table, Map<String, dynamic> data, {ConflictAlgorithm? conflictAlgorithm}) async {
    final db = _database;
    if (db == null) return -1;
    
    try {
      return await db.insert(
        table, 
        data, 
        conflictAlgorithm: conflictAlgorithm
      );
    } catch (e) {
      debugPrint('Error inserting data: $e');
      return -1;
    }
  }
  
  /// Execute database query
  Future<List<Map<String, dynamic>>> query(
    String table, {
    List<String>? columns,
    String? where,
    List<dynamic>? whereArgs,
    String? orderBy,
    int? limit
  }) async {
    final db = _database;
    if (db == null) return [];
    
    try {
      return await db.query(
        table,
        columns: columns,
        where: where,
        whereArgs: whereArgs,
        orderBy: orderBy,
        limit: limit
      );
    } catch (e) {
      debugPrint('Error querying data: $e');
      return [];
    }
  }
  
  /// Create a database batch
  Future<Batch?> batch() async {
    final db = _database;
    return db?.batch();
  }
  
  /// Clear all cached data
  Future<void> clearCache() async {
    final db = _database;
    if (db == null) return;
    
    await db.delete('products');
    await db.delete('categories');
  }
  
  /// Save general data to key-value store
  Future<bool> saveData(String key, String value) async {
    final db = _database;
    if (db == null) return false;
    
    try {
      await db.insert(
        'key_value_store',
        {
          'key': key,
          'value': value,
          'lastUpdated': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return true;
    } catch (e) {
      debugPrint('Error saving data: $e');
      return false;
    }
  }
  
  /// Get data from key-value store
  Future<String?> getData(String key) async {
    final db = _database;
    if (db == null) return null;
    
    try {
      final results = await db.query(
        'key_value_store',
        columns: ['value'],
        where: 'key = ?',
        whereArgs: [key],
      );
      
      if (results.isEmpty) {
        return null;
      }
      
      return results.first['value'] as String;
    } catch (e) {
      debugPrint('Error getting data: $e');
      return null;
    }
  }

  /// Delete data from key-value store
  Future<bool> removeData(String key) async {
    final db = _database;
    if (db == null) return false;
    
    try {
      await db.delete(
        'key_value_store',
        where: 'key = ?',
        whereArgs: [key],
      );
      return true;
    } catch (e) {
      debugPrint('Error removing data: $e');
      return false;
    }
  }
  
  /// Close database when done
  Future<void> dispose() async {
    await _database?.close();
    _database = null;
    _instance = null;
  }
}