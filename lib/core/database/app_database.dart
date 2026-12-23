import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

/// Enhanced database service with offline-first support
/// - Multi-table schema for local persistence
/// - Sync queue for offline write operations
/// - Cache metadata for TTL management
/// - Transaction support for data consistency
class AppDatabase {
  static final AppDatabase _instance = AppDatabase._internal();
  static AppDatabase get instance => _instance;

  Database? _database;
  static const String _dbName = 'zemen.db';
  static const int _dbVersion = 4; // Account-scoped entity store and typed outbox

  AppDatabase._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = join(await getDatabasesPath(), _dbName);
    return await openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createAllTables(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Handle schema migrations
    if (oldVersion < 2) {
      // Freshly create the current schema; it already includes account scope.
      await _createTablesV2(db);
    }
    if (oldVersion < 3) {
      // Version-1 installations may have an older anonymous queue even when
      // the other tables already exist. Inspect the real schema rather than
      // relying only on the database version.
      final columns = await db.rawQuery('PRAGMA table_info(sync_queue)');
      final hasOwnerColumn =
          columns.any((column) => column['name'] == 'userId');
      if (!hasOwnerColumn) {
        // Anonymous legacy rows cannot safely be assigned to an account.
        await db.execute('DROP INDEX IF EXISTS idx_sync_queue_priority');
        await db.execute('ALTER TABLE sync_queue RENAME TO sync_queue_legacy');
        await db.execute('''
          CREATE TABLE sync_queue(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            userId TEXT NOT NULL,
            endpoint TEXT NOT NULL,
            method TEXT NOT NULL,
            data TEXT,
            headers TEXT,
            entityType TEXT,
            entityId TEXT,
            priority INTEGER DEFAULT 0,
            retries INTEGER DEFAULT 0,
            maxRetries INTEGER DEFAULT 3,
            lastRetryTime INTEGER,
            error TEXT,
            createdAt INTEGER NOT NULL,
            UNIQUE(userId, endpoint, method, entityId)
          )
        ''');
        await db.execute('DROP TABLE sync_queue_legacy');
        await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_sync_queue_user_priority ON sync_queue(userId, priority DESC, createdAt ASC)',
        );
        await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_sync_queue_retries ON sync_queue(retries)',
        );
      }
    }
    if (oldVersion < 4) {
      await _createLocalFirstTables(db);
    }
  }

  Future<void> _createAllTables(Database db) async {
    await _createTablesV2(db);
    await _createLocalFirstTables(db);
  }

  Future<void> _createLocalFirstTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_entities(
        owner_user_id TEXT NOT NULL,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        payload TEXT NOT NULL,
        server_version INTEGER,
        updated_at INTEGER NOT NULL,
        sync_state TEXT NOT NULL DEFAULT 'synced',
        deleted_at INTEGER,
        PRIMARY KEY(owner_user_id, entity_type, entity_id)
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_local_entities_owner_type_updated
      ON local_entities(owner_user_id, entity_type, updated_at DESC)
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_cursors(
        owner_user_id TEXT NOT NULL,
        entity_type TEXT NOT NULL,
        last_sequence INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL,
        PRIMARY KEY(owner_user_id, entity_type)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_outbox(
        mutation_id TEXT PRIMARY KEY,
        owner_user_id TEXT NOT NULL,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        mutation_type TEXT NOT NULL,
        payload TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        attempts INTEGER NOT NULL DEFAULT 0,
        retry_after INTEGER,
        status TEXT NOT NULL DEFAULT 'pending',
        last_error TEXT
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_sync_outbox_owner_ready
      ON sync_outbox(owner_user_id, status, retry_after, created_at)
    ''');
  }

  Future<void> _createTablesV2(Database db) async {
    // 1. USER PROFILE TABLE
    await db.execute('''
      CREATE TABLE IF NOT EXISTS user_profile(
        id TEXT PRIMARY KEY,
        data TEXT NOT NULL,
        lastSynced INTEGER NOT NULL,
        createdAt INTEGER NOT NULL,
        updatedAt INTEGER NOT NULL
      )
    ''');

    // 2. PRODUCTS TABLE
    await db.execute('''
      CREATE TABLE IF NOT EXISTS products(
        id TEXT PRIMARY KEY,
        data TEXT NOT NULL,
        category TEXT,
        brand TEXT,
        rating REAL,
        lastSynced INTEGER NOT NULL,
        createdAt INTEGER NOT NULL,
        updatedAt INTEGER NOT NULL,
        UNIQUE(id)
      )
    ''');

    // 3. PRODUCT DETAILS (Extended metadata)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS product_details(
        productId TEXT PRIMARY KEY,
        description TEXT,
        specifications TEXT,
        reviews TEXT,
        lastUpdated INTEGER NOT NULL,
        FOREIGN KEY(productId) REFERENCES products(id) ON DELETE CASCADE
      )
    ''');

    // 4. CART TABLE
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cart(
        id TEXT PRIMARY KEY,
        productId TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        syncStatus TEXT DEFAULT 'synced',
        localChangeTimestamp INTEGER,
        lastSynced INTEGER NOT NULL,
        FOREIGN KEY(productId) REFERENCES products(id)
      )
    ''');

    // 5. WISHLIST TABLE
    await db.execute('''
      CREATE TABLE IF NOT EXISTS wishlist(
        id TEXT PRIMARY KEY,
        productId TEXT NOT NULL,
        syncStatus TEXT DEFAULT 'synced',
        addedAt INTEGER NOT NULL,
        lastSynced INTEGER NOT NULL,
        FOREIGN KEY(productId) REFERENCES products(id)
      )
    ''');

    // 6. ORDERS TABLE
    await db.execute('''
      CREATE TABLE IF NOT EXISTS orders(
        id TEXT PRIMARY KEY,
        data TEXT NOT NULL,
        syncStatus TEXT DEFAULT 'synced',
        localChangeTimestamp INTEGER,
        createdAt INTEGER NOT NULL,
        updatedAt INTEGER NOT NULL,
        lastSynced INTEGER NOT NULL
      )
    ''');

    // 7. SYNC QUEUE TABLE (for offline operations)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_queue(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId TEXT NOT NULL,
        endpoint TEXT NOT NULL,
        method TEXT NOT NULL,
        data TEXT,
        headers TEXT,
        entityType TEXT,
        entityId TEXT,
        priority INTEGER DEFAULT 0,
        retries INTEGER DEFAULT 0,
        maxRetries INTEGER DEFAULT 3,
        lastRetryTime INTEGER,
        error TEXT,
        createdAt INTEGER NOT NULL,
        UNIQUE(userId, endpoint, method, entityId)
      )
    ''');

    // 8. CACHE METADATA TABLE (TTL tracking)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cache_metadata(
        key TEXT PRIMARY KEY,
        dataType TEXT NOT NULL,
        expiresAt INTEGER NOT NULL,
        createdAt INTEGER NOT NULL,
        size INTEGER,
        metadata TEXT
      )
    ''');

    // 9. IMAGE CACHE TABLE
    await db.execute('''
      CREATE TABLE IF NOT EXISTS image_cache(
        id TEXT PRIMARY KEY,
        url TEXT UNIQUE NOT NULL,
        localPath TEXT UNIQUE NOT NULL,
        size INTEGER,
        lastAccessed INTEGER NOT NULL,
        createdAt INTEGER NOT NULL
      )
    ''');

    // 10. SEARCH HISTORY TABLE
    await db.execute('''
      CREATE TABLE IF NOT EXISTS search_history(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        query TEXT NOT NULL,
        results TEXT,
        searchedAt INTEGER NOT NULL,
        expiresAt INTEGER NOT NULL
      )
    ''');

    // 11. FAVORITES TABLE
    await db.execute('''
      CREATE TABLE IF NOT EXISTS favorites(
        id TEXT PRIMARY KEY,
        productId TEXT NOT NULL,
        userId TEXT NOT NULL,
        addedAt INTEGER NOT NULL,
        syncStatus TEXT DEFAULT 'synced',
        FOREIGN KEY(productId) REFERENCES products(id)
      )
    ''');

    // 12. TRANSACTION LOGS TABLE (audit trail)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS transaction_logs(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        action TEXT NOT NULL,
        entityType TEXT NOT NULL,
        entityId TEXT,
        changes TEXT,
        timestamp INTEGER NOT NULL
      )
    ''');

    // Create indexes for performance
    await _createIndexes(db);
  }

  Future<void> _createIndexes(Database db) async {
    // Product indexes
    await db.execute('CREATE INDEX IF NOT EXISTS idx_products_category ON products(category)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_products_brand ON products(brand)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_products_rating ON products(rating)');

    // Cart/Wishlist indexes
    await db.execute('CREATE INDEX IF NOT EXISTS idx_cart_syncStatus ON cart(syncStatus)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_wishlist_syncStatus ON wishlist(syncStatus)');

    // Order indexes
    await db.execute('CREATE INDEX IF NOT EXISTS idx_orders_syncStatus ON orders(syncStatus)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_orders_createdAt ON orders(createdAt)');

    // Sync queue indexes. Older installations may still have the
    // anonymous v1 queue until the upgrade migration rebuilds it.
    final queueColumns = await db.rawQuery('PRAGMA table_info(sync_queue)');
    if (queueColumns.any((column) => column['name'] == 'userId')) {
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_sync_queue_user_priority '
        'ON sync_queue(userId, priority DESC, createdAt ASC)',
      );
    } else {
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_sync_queue_priority '
        'ON sync_queue(priority DESC, createdAt ASC)',
      );
    }
    await db.execute('CREATE INDEX IF NOT EXISTS idx_sync_queue_retries ON sync_queue(retries)');

    // Cache metadata indexes
    await db.execute('CREATE INDEX IF NOT EXISTS idx_cache_metadata_expiresAt ON cache_metadata(expiresAt)');

    // Image cache indexes
    await db.execute('CREATE INDEX IF NOT EXISTS idx_image_cache_lastAccessed ON image_cache(lastAccessed)');
  }

  // ============ UTILITY METHODS ============

  /// Get all expired cache entries
  Future<List<Map<String, dynamic>>> getExpiredCacheEntries() async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;
    return await db.query(
      'cache_metadata',
      where: 'expiresAt <= ?',
      whereArgs: [now],
    );
  }

  /// Delete expired cache entries
  Future<int> deleteExpiredCache() async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;
    return await db.delete(
      'cache_metadata',
      where: 'expiresAt <= ?',
      whereArgs: [now],
    );
  }

  /// Get all pending sync items
  Future<List<Map<String, dynamic>>> getPendingSyncItems() async {
    final db = await database;
    return await db.query(
      'sync_queue',
      where: 'retries < maxRetries',
      orderBy: 'priority DESC, createdAt ASC, id ASC',
    );
  }

  /// Mark sync item as synced
  Future<int> markSyncItemAsProcessed(int queueId) async {
    final db = await database;
    return await db.delete('sync_queue', where: 'id = ?', whereArgs: [queueId]);
  }

  /// Update sync item retry count
  Future<int> updateSyncItemRetries(int queueId, int retries, {String? error}) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;
    return await db.update(
      'sync_queue',
      {
        'retries': retries,
        'lastRetryTime': now,
        if (error != null) 'error': error,
      },
      where: 'id = ?',
      whereArgs: [queueId],
    );
  }

  /// Clear all user data (logout)
  Future<void> clearAllUserData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('products');
      await txn.delete('cart');
      await txn.delete('wishlist');
      await txn.delete('favorites');
      await txn.delete('orders');
      await txn.delete('search_history');
      await txn.delete('user_profile');
      await txn.delete('product_details');
      await txn.delete('sync_queue');\n      await txn.delete('local_entities');\n      await txn.delete('sync_cursors');\n      await txn.delete('sync_outbox');
      await txn.delete('cache_metadata');
      await txn.delete('image_cache');
    });
  }

  /// Clear old cached data (maintenance)
  Future<void> clearOldCache({Duration? olderThan}) async {
    final db = await database;
    final cutoffTime =
        DateTime.now().subtract(olderThan ?? Duration(days: 7)).millisecondsSinceEpoch;
    await db.delete(
      'cache_metadata',
      where: 'createdAt < ?',
      whereArgs: [cutoffTime],
    );
  }

  /// Get database statistics
  Future<Map<String, dynamic>> getDatabaseStats() async {
    final db = await database;
    
    final stats = <String, dynamic>{};
    
    // Count records in each table
    final tables = [
      'user_profile', 'products', 'cart', 'wishlist', 
      'orders', 'sync_queue', 'cache_metadata', 'image_cache',\n      'local_entities', 'sync_cursors', 'sync_outbox'
    ];
    
    for (final table in tables) {
      final result = await db.rawQuery('SELECT COUNT(*) as count FROM $table');
      stats[table] = result.isNotEmpty ? result.first['count'] : 0;
    }

    // Get pending sync count
    final pendingSyncResult = await db.rawQuery(
      'SELECT COUNT(*) as count FROM sync_queue WHERE retries < maxRetries'
    );
    stats['pendingSync'] = 
        pendingSyncResult.isNotEmpty ? pendingSyncResult.first['count'] : 0;

    return stats;
  }

  /// Close database connection
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
