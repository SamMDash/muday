import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:zemen/features/products/data/models/product.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  static DatabaseService get instance => _instance;
  
  DatabaseService._internal();
  
  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'zemen_app.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Create products table
    await db.execute('''
      CREATE TABLE products(
        id TEXT PRIMARY KEY,
        data TEXT NOT NULL,
        lastUpdated INTEGER NOT NULL
      )
    ''');
    
    // Create cart table
    await db.execute('''
      CREATE TABLE cart(
        id TEXT PRIMARY KEY,
        productId TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        lastUpdated INTEGER NOT NULL
      )
    ''');
    
    // Create wishlist table
    await db.execute('''
      CREATE TABLE wishlist(
        id TEXT PRIMARY KEY,
        productId TEXT NOT NULL,
        lastUpdated INTEGER NOT NULL
      )
    ''');
    
    // Create orders table
    await db.execute('''
      CREATE TABLE orders(
        id TEXT PRIMARY KEY,
        data TEXT NOT NULL,
        syncStatus TEXT NOT NULL,
        lastUpdated INTEGER NOT NULL
      )
    ''');
    
    // Create sync queue table
    await db.execute('''
      CREATE TABLE sync_queue(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        endpoint TEXT NOT NULL,
        method TEXT NOT NULL,
        data TEXT,
        headers TEXT,
        created INTEGER NOT NULL,
        retries INTEGER DEFAULT 0
      )
    ''');
  }
  
  // PRODUCT METHODS
  
  Future<void> saveProducts(List<Product> products) async {
    final db = await database;
    final batch = db.batch();
    final now = DateTime.now().millisecondsSinceEpoch;
    
    for (var product in products) {
      final productMap = {
        'id': product.id,
        'data': jsonEncode({
          '_id': product.id,
          'name': product.name,
          'description': product.description,
          'price': product.price,
          'category': product.category,
          'color': product.color,
          'images': product.images,
          'brand': product.brand,
          'countInStock': product.countInStock,
          'rating': product.rating,
          'numReviews': product.numReviews,
          'material': product.material,
          'discount': product.discount,
        }),
        'lastUpdated': now,
      };
      
      batch.insert(
        'products',
        productMap,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    
    await batch.commit(noResult: true);
  }

  Future<List<Product>> getOfflineProducts({
    String? category,
    String? keyword,
    int? limit,
    int? page,
  }) async {
    final db = await database;
    
    var products = <Product>[];
    List<Map<String, dynamic>> maps = await db.query('products');
    
    products = maps.map((map) {
      final data = jsonDecode(map['data']);
      return Product.fromJson(data);
    }).toList();
    
    // Apply filters if provided
    if (keyword != null && keyword.isNotEmpty) {
      final lowercaseKeyword = keyword.toLowerCase();
      products = products.where((p) => 
        p.name.toLowerCase().contains(lowercaseKeyword) || 
        p.description.toLowerCase().contains(lowercaseKeyword)
      ).toList();
    }
    
    if (category != null && category.isNotEmpty) {
      products = products.where((p) => p.category == category).toList();
    }
    
    // Apply pagination if provided
    if (page != null && limit != null) {
      final startIndex = (page - 1) * limit;
      if (startIndex < products.length) {
        final endIndex = startIndex + limit;
        products = products.sublist(
          startIndex, 
          endIndex < products.length ? endIndex : products.length
        );
      } else {
        products = [];
      }
    }
    
    return products;
  }

  Future<Product?> getOfflineProductById(String id) async {
    final db = await database;
    
    final List<Map<String, dynamic>> maps = await db.query(
      'products',
      where: 'id = ?',
      whereArgs: [id],
    );
    
    if (maps.isNotEmpty) {
      final data = jsonDecode(maps.first['data']);
      return Product.fromJson(data);
    }
    
    return null;
  }
  
  // CART METHODS
  
  Future<void> addToCart(String productId, int quantity) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;
    
    // Check if product exists in offline database first
    final productExists = await getOfflineProductById(productId);
    if (productExists == null) {
      throw Exception('Product not available offline');
    }
    
    // Add to cart
    await db.insert(
      'cart',
      {
        'id': '${productId}_$now',
        'productId': productId,
        'quantity': quantity,
        'lastUpdated': now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    
    // Add sync operation to queue
    await addToSyncQueue(
      endpoint: '/api/v1/cart',
      method: 'POST',
      data: {'productId': productId, 'quantity': quantity},
    );
  }
  
  // SYNC QUEUE METHODS
  
  Future<void> addToSyncQueue({
    required String endpoint,
    required String method,
    Map<String, dynamic>? data,
    Map<String, String>? headers,
  }) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;
    
    await db.insert(
      'sync_queue',
      {
        'endpoint': endpoint,
        'method': method,
        'data': data != null ? jsonEncode(data) : null,
        'headers': headers != null ? jsonEncode(headers) : null,
        'created': now,
        'retries': 0,
      },
    );
  }
  
  Future<List<Map<String, dynamic>>> getPendingSyncOperations() async {
    final db = await database;
    
    final List<Map<String, dynamic>> maps = await db.query('sync_queue');
    return maps.map((map) {
      return {
        'id': map['id'],
        'endpoint': map['endpoint'],
        'method': map['method'],
        'data': map['data'] != null ? jsonDecode(map['data']) : null,
        'headers': map['headers'] != null ? jsonDecode(map['headers']) : null,
        'created': map['created'],
        'retries': map['retries'],
      };
    }).toList();
  }
  
  Future<void> removeSyncOperation(int id) async {
    final db = await database;
    await db.delete(
      'sync_queue',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
  
  Future<void> incrementSyncRetryCount(int id) async {
    final db = await database;
    await db.rawUpdate(
      'UPDATE sync_queue SET retries = retries + 1 WHERE id = ?',
      [id],
    );
  }
  
  // Helper methods
  
  Future<void> clearAllData() async {
    final db = await database;
    await db.delete('products');
    await db.delete('cart');
    await db.delete('wishlist');
    await db.delete('orders');
    await db.delete('sync_queue');
  }
}