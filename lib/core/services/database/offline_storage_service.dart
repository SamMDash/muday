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

  /// Connectivity instance for network monitoring
  final Connectivity _connectivity;

  /// Private constructor
  OfflineStorageService._({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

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
  }) : _connectivity = connectivity ?? Connectivity() {
    _initDatabase();
  }

  /// Initialize the SQLite database
  Future<void> _initDatabase() async {
    if (_database != null) return;

    try {
      // Check if we're on web platform - use in-memory database
      if (kIsWeb) {
        _database = await openDatabase(
          inMemoryDatabasePath,
          version: dbVersion,
          onCreate: _createTables,
        );
        if (kDebugMode) {
          debugPrint('Initialized in-memory database for web platform');
        }
        return;
      }

      // For mobile/desktop platforms, use persistent storage
      try {
        final documentsDirectory = await getApplicationDocumentsDirectory();
        final dbPath = path.join(documentsDirectory.path, dbName);

        _database = await openDatabase(
          dbPath,
          version: dbVersion,
          onCreate: _createTables,
        );

        // Setup connectivity monitoring for auto-sync
        _connectivity.onConnectivityChanged.listen(_handleConnectivityChange);
      } catch (pathProviderError) {
        // Fallback to in-memory database if path_provider fails
        if (kDebugMode) {
          debugPrint(
            'Path provider failed: $pathProviderError. Using in-memory database.',
          );
        }
        _database = await openDatabase(
          inMemoryDatabasePath,
          version: dbVersion,
          onCreate: _createTables,
        );
      }
    } catch (e) {
      debugPrint('Database initialization error: $e');
      // Create a minimal in-memory database as final fallback
      try {
        _database = await openDatabase(
          inMemoryDatabasePath,
          version: dbVersion,
          onCreate: _createTables,
        );
        if (kDebugMode) {
          debugPrint(
            'Fallback to in-memory database due to initialization error: $e',
          );
        }
      } catch (fallbackError) {
        debugPrint('Failed to initialize fallback database: $fallbackError');
      }
    }
  }

  /// Create database tables
  Future<void> _createTables(Database db, int version) async {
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

    // Create reviews table
    await db.execute('''
      CREATE TABLE reviews(
        id TEXT PRIMARY KEY,
        productId TEXT NOT NULL,
        userId TEXT NOT NULL,
        rating INTEGER NOT NULL,
        comment TEXT NOT NULL,
        isHelpful INTEGER DEFAULT 0,
        createdAt INTEGER NOT NULL,
        updatedAt INTEGER NOT NULL
      )
    ''');
  }

  /// Handle connectivity changes
  Future<void> _handleConnectivityChange(
    List<ConnectivityResult> results,
  ) async {
    if (results.contains(ConnectivityResult.mobile) ||
        results.contains(ConnectivityResult.wifi)) {
      // Trigger sync when connection is available
      syncPendingChanges();
    }
  }

  /// Execute pending sync operations
  Future<void> syncPendingChanges() async {
    final db = _database;
    if (db == null || !await isOnline()) return;

    final pendingOperations = await db.query(
      'sync_queue',
      orderBy: 'createdAt ASC',
    );

    for (final operation in pendingOperations) {
      try {
        // Process each operation
        // This would typically involve calling the appropriate API endpoints
        await db.delete(
          'sync_queue',
          where: 'id = ?',
          whereArgs: [operation['id']],
        );
      } catch (e) {
        debugPrint('Error syncing operation ${operation['id']}: $e');
        // Keep the operation in queue for retry
      }
    }
  }

  /// Check if device is online
  Future<bool> isOnline() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return !results.contains(ConnectivityResult.none);
    } catch (e) {
      // If connectivity check fails, assume we're offline
      return false;
    }
  }

  /// Add operation to sync queue for later execution
  Future<void> addToSyncQueue({
    required String entityType,
    required String entityId,
    required String operation,
    required Map<String, dynamic> data,
  }) async {
    final db = _database;
    if (db == null) return;

    await db.insert('sync_queue', {
      'entityType': entityType,
      'entityId': entityId,
      'operation': operation,
      'data': jsonEncode(data),
      'createdAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  /// Query database with optional named parameters (similar to sqflite API)
  Future<List<Map<String, dynamic>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<dynamic>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) async {
    final db = _database;
    if (db == null) return [];

    try {
      return await db.query(
        table,
        distinct: distinct,
        columns: columns,
        where: where,
        whereArgs: whereArgs,
        groupBy: groupBy,
        having: having,
        orderBy: orderBy,
        limit: limit,
        offset: offset,
      );
    } catch (e) {
      debugPrint('Query error: $e');
      return [];
    }
  }

  /// Insert data into table
  Future<int> insert(
    String table,
    Map<String, dynamic> values, {
    String? nullColumnHack,
    ConflictAlgorithm? conflictAlgorithm,
  }) async {
    final db = _database;
    if (db == null) return -1;

    try {
      return await db.insert(
        table,
        values,
        nullColumnHack: nullColumnHack,
        conflictAlgorithm: conflictAlgorithm,
      );
    } catch (e) {
      debugPrint('Insert error: $e');
      return -1;
    }
  }

  /// Update data in table
  Future<int> update(
    String table,
    Map<String, dynamic> values, {
    String? where,
    List<dynamic>? whereArgs,
    ConflictAlgorithm? conflictAlgorithm,
  }) async {
    final db = _database;
    if (db == null) return 0;

    try {
      return await db.update(
        table,
        values,
        where: where,
        whereArgs: whereArgs,
        conflictAlgorithm: conflictAlgorithm,
      );
    } catch (e) {
      debugPrint('Update error: $e');
      return 0;
    }
  }

  /// Delete data from table
  Future<int> delete(
    String table, {
    String? where,
    List<dynamic>? whereArgs,
  }) async {
    final db = _database;
    if (db == null) return 0;

    try {
      return await db.delete(table, where: where, whereArgs: whereArgs);
    } catch (e) {
      debugPrint('Delete error: $e');
      return 0;
    }
  }

  /// Execute raw SQL query
  Future<List<Map<String, dynamic>>> rawQuery(
    String sql, [
    List<dynamic>? arguments,
  ]) async {
    final db = _database;
    if (db == null) return [];

    try {
      return await db.rawQuery(sql, arguments);
    } catch (e) {
      debugPrint('Raw query error: $e');
      return [];
    }
  }

  /// Execute raw SQL without returning results
  Future<void> rawExecute(String sql, [List<dynamic>? arguments]) async {
    final db = _database;
    if (db == null) return;

    try {
      await db.execute(sql, arguments);
    } catch (e) {
      debugPrint('Raw execute error: $e');
    }
  }

  /// Execute a query without returning results (legacy method name)
  Future<void> executeQuery(String sql, [List<dynamic>? arguments]) async {
    return rawExecute(sql, arguments);
  }

  /// Update product inventory in local database
  Future<void> updateProductInventory(
    String productId,
    int countInStock, [
    double? price,
    double? discount,
  ]) async {
    final db = _database;
    if (db == null) return;

    try {
      final updateData = <String, dynamic>{
        'countInStock': countInStock,
        'lastUpdated': DateTime.now().millisecondsSinceEpoch,
      };

      if (price != null) {
        updateData['price'] = price;
      }
      
      if (discount != null) {
        updateData['discount'] = discount;
      }

      await db.update(
        'products',
        updateData,
        where: 'id = ?',
        whereArgs: [productId],
      );
    } catch (e) {
      debugPrint('Error updating product inventory: $e');
    }
  }

  /// Get a batch for bulk operations
  Future<Batch?> batch() async {
    final db = _database;
    return db?.batch();
  }

  /// Save products to local database for offline access
  Future<void> saveProductsOffline(List<Product> products) async {
    final db = _database;
    if (db == null) return;

    final batch = db.batch();
    final now = DateTime.now().millisecondsSinceEpoch;

    for (final product in products) {
      batch.insert('products', {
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
        'imageUrl': product.images.isNotEmpty ? product.images[0] : '',
        'thumbnailUrl': product.images.length > 1 ? product.images[1] : null,
        'color': jsonEncode(product.colors),
        'data': jsonEncode(product.toJson()),
        'lastUpdated': now,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }

    await batch.commit();
  }

  /// Load products from local database for offline access
  Future<List<Product>> loadProductsOffline({
    String? categoryId,
    int page = 1,
    int limit = 10,
  }) async {
    final db = _database;
    if (db == null) return [];

    String query = 'SELECT data FROM products';
    List<dynamic> arguments = [];

    if (categoryId != null) {
      query += ' WHERE category = ?';
      arguments.add(categoryId);
    }

    query += ' ORDER BY lastUpdated DESC LIMIT ? OFFSET ?';
    arguments.addAll([limit, (page - 1) * limit]);

    final results = await db.rawQuery(query, arguments);

    return results.map((row) {
      final data = jsonDecode(row['data'] as String);
      return Product.fromJson(data);
    }).toList();
  }

  /// Get products (alias for loadProductsOffline for backward compatibility)
  Future<List<Product>> getProducts({
    String? categoryId,
    int page = 1,
    int limit = 10,
  }) async {
    return loadProductsOffline(
      categoryId: categoryId,
      page: page,
      limit: limit,
    );
  }

  /// Close database connection
  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
