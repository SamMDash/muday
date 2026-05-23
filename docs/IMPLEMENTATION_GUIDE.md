# Zemen Offline-First System - Implementation Guide

## Quick Start

### 1. Initialize System (main.dart)

```dart
import 'package:zemen/core/sync/offline_first_initializer.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize offline-first system
  await OfflineFirstInitializer.initialize(
    httpClient: dioInstance,
    cacheConfig: const CacheConfig(
      productTtl: Duration(hours: 24),
      profileTtl: Duration(hours: 1),
      searchTtl: Duration(minutes: 30),
    ),
    syncConfig: const SyncSchedulerConfig(
      syncInterval: Duration(minutes: 5),
      syncOnConnect: true,
      periodicSync: true,
    ),
  );
  
  runApp(ProviderScope(child: MyApp()));
}
```

### 2. Use Connectivity Providers

```dart
class MyScreen extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOnline = ref.watch(isOnlineProvider);
    final pendingCount = ref.watch(pendingSyncCountProvider);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Screen'),
        actions: [
          if (!isOnline)
            Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.cloud_off),
                  SizedBox(width: 8),
                  Text('Offline'),
                ],
              ),
            ),
        ],
      ),
      body: isOnline ? _buildOnlineContent() : _buildOfflineContent(),
    );
  }
}
```

### 3. Implement Repository Pattern

```dart
class UserRepository {
  final Dio _dio;
  final AppDatabase _database = AppDatabase.instance;
  final LocalPersistenceManager _cache = LocalPersistenceManager.instance;
  final ConnectivityHandler _connectivity = ConnectivityHandler.instance;

  Future<User?> getProfile() async {
    // Try cache first
    if (!_connectivity.isOnline) {
      return await _getCachedProfile();
    }

    try {
      final response = await _dio.get('/api/profile');
      final user = User.fromJson(response.data);
      
      // Save to local DB
      await _saveUserToDb(user);
      
      // Update cache
      await _cache.saveWithCache(
        key: 'user_profile',
        data: user,
        dataType: 'profile',
        ttl: const Duration(hours: 1),
      );
      
      return user;
    } catch (e) {
      // Return cached on error
      return await _getCachedProfile();
    }
  }

  Future<User?> _getCachedProfile() async {
    final db = await _database.database;
    final results = await db.query('user_profile', limit: 1);
    if (results.isEmpty) return null;
    
    final data = jsonDecode(results.first['data'] as String);
    return User.fromJson(data);
  }

  Future<void> _saveUserToDb(User user) async {
    final db = await _database.database;
    await db.insert(
      'user_profile',
      {
        'id': user.id,
        'data': jsonEncode(user.toJson()),
        'lastSynced': DateTime.now().millisecondsSinceEpoch,
        'createdAt': DateTime.now().millisecondsSinceEpoch,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
```

### 4. Queue Offline Changes

```dart
class CartRepository {
  final SyncManager _syncManager = SyncManager.instance;
  
  Future<void> addToCart(String productId, int quantity) async {
    try {
      final response = await _dio.post(
        '/api/cart/add',
        data: {'productId': productId, 'quantity': quantity},
      );
      // Handle success
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.unknown) {
        // Queue for later sync
        await _syncManager.queueOperation(
          endpoint: '/api/cart/add',
          method: 'POST',
          data: {'productId': productId, 'quantity': quantity},
          entityType: 'cart_item',
          entityId: productId,
          priority: 1, // High priority for cart
        );
      }
    }
  }
}
```

### 5. Precache Images

```dart
class ProductProvider {
  final ImageCacheManager _imageCache = ImageCacheManager.instance;

  Future<void> precacheProductImages(List<Product> products) async {
    final imageUrls = products
        .expand((p) => p.images)
        .toList();
    
    await _imageCache.precacheImages(
      imageUrls,
      skipExisting: true,
    );
  }
}
```

## Architecture Patterns

### Stale-While-Revalidate

```dart
Future<List<Product>> getProducts({bool forceRefresh = false}) async {
  // Return cached if available (even if stale)
  if (!forceRefresh) {
    final cached = await _getCachedProducts();
    if (cached != null) {
      // Trigger background refresh
      unawaited(_refreshInBackground());
      return cached;
    }
  }
  
  // Fetch fresh from API
  return await _fetchFromAPI();
}
```

### Optimistic Updates

```dart
Future<void> updateProfile(User user) async {
  // Update local immediately
  await _saveUserToDb(user);
  notifyListeners(); // UI reacts immediately
  
  try {
    // Sync to server in background
    await _dio.put('/api/profile', data: user);
  } catch (e) {
    // Queue for retry
    await _syncManager.queueOperation(
      endpoint: '/api/profile',
      method: 'PUT',
      data: user.toJson(),
    );
    
    // Revert local if critical error
    if (isNetworkError(e)) {
      // User in offline mode, keep local changes
    } else {
      // Server error, revert
      await _revertToServerVersion();
    }
  }
}
```

### Event-Driven Sync

```dart
void setupSyncTriggers() {
  // Sync when device comes online
  ConnectivityHandler.instance.addOnlineCallback(() async {
    await SyncScheduler.instance.triggerSync();
  });
  
  // Sync after user action
  ref.watch(addToCartProvider).whenData((_) {
    SyncScheduler.instance.triggerSync();
  });
}
```

## Best Practices

### 1. Define Cache TTLs Appropriately

```dart
const productCacheTtl = Duration(hours: 24);      // Products don't change often
const profileCacheTtl = Duration(hours: 1);       // Profile updates more often
const searchCacheTtl = Duration(minutes: 30);     // Search results are volatile
const cartCacheTtl = Duration(minutes: 5);        // Cart is frequently modified
```

### 2. Use Transactions for Consistency

```dart
await _database.database.transaction((txn) async {
  // Update cart
  await txn.update('cart', {...});
  // Update sync queue
  await txn.insert('sync_queue', {...});
  // Ensure both succeed or both rollback
});
```

### 3. Handle Errors Gracefully

```dart
try {
  final product = await _fetchProductDetails(id);
  return product;
} catch (e) {
  // Try cache
  final cached = await _getCachedProduct(id);
  if (cached != null) return cached;
  
  // Show error
  throw ProductNotAvailableException('Product unavailable');
}
```

### 4. Monitor Cache Performance

```dart
// Log cache hit rate
final stats = await LocalPersistenceManager.instance.getCacheStats();
logger.info('Cache Hit Rate: ${stats['hitRate']}');

// Clear expired cache regularly
await LocalPersistenceManager.instance.cleanupExpiredCache();
```

### 5. Clean Up Old Data

```dart
// Run cleanup monthly
await ImageCacheManager.instance.cleanupOldImages();
await LocalPersistenceManager.instance.clearOldCache(
  olderThan: Duration(days: 30),
);
```

## Testing

### Test Offline Scenarios

```dart
testWidgets('Product list shows cached data offline', (tester) async {
  // Simulate offline
  await ConnectivityHandler.instance.setOffline();
  
  // Navigate to products
  await tester.pumpWidget(MyApp());
  
  // Verify cached data is shown
  expect(find.byType(ProductCard), findsWidgets);
  
  // Verify offline indicator
  expect(find.byIcon(Icons.cloud_off), findsOneWidget);
});
```

### Test Sync Queue

```dart
test('Queued cart additions sync when online', () async {
  // Add item offline
  await repository.addToCart('123', 1);
  
  // Verify queued
  final pending = await SyncManager.instance.getPendingOperations();
  expect(pending.length, 1);
  
  // Come online
  ConnectivityHandler.instance.setOnline();
  await Future.delayed(Duration(seconds: 1));
  
  // Verify synced
  final afterSync = await SyncManager.instance.getPendingOperations();
  expect(afterSync.length, 0);
});
```

## Troubleshooting

### Issue: Cache not updating
- Check TTL configuration
- Verify cache invalidation logic
- Ensure DB transaction completed

### Issue: Offline operations not syncing
- Check connectivity handler
- Verify sync queue table has entries
- Review sync scheduler logs
- Check HTTP client timeouts

### Issue: High memory usage
- Increase cleanup frequency
- Reduce TTLs
- Clear image cache more aggressively
- Profile with memory tools

### Issue: Database locked errors
- Reduce concurrent operations
- Use transactions properly
- Increase SQL timeout
- Check for deadlocks in logs

## API Reference

### OfflineFirstInitializer

```dart
await OfflineFirstInitializer.initialize(
  httpClient: dioInstance,
  cacheConfig: CacheConfig(...),
  syncConfig: SyncSchedulerConfig(...),
);
```

### LocalPersistenceManager

```dart
// Save with TTL
await manager.saveWithCache(
  key: 'key',
  data: data,
  dataType: 'type',
  ttl: Duration(hours: 1),
);

// Get from cache
final entry = await manager.getFromCache(
  key: 'key',
  fromJson: Model.fromJson,
  dataType: 'type',
);

// Invalidate
await manager.invalidateCache(key: 'key');
```

### SyncManager

```dart
// Queue operation
await syncManager.queueOperation(
  endpoint: '/api/endpoint',
  method: 'POST',
  data: {...},
  entityType: 'type',
  entityId: 'id',
);

// Get pending
List<SyncOperation> ops = await syncManager.getPendingOperations();

// Process sync
int count = await syncManager.processPendingOperations(dioClient);
```

### ImageCacheManager

```dart
// Download and cache
String? path = await imageCache.downloadAndCacheImage(url);

// Precache multiple
int cached = await imageCache.precacheImages(urls);

// Get local path
String? localPath = await imageCache.getCachedImagePath(url);

// Clear cache
await imageCache.clearCache();
```

## Next Steps

1. Integrate with existing features
2. Add UI indicators for offline/sync status
3. Implement cache management settings screen
4. Test with poor network conditions
5. Deploy and monitor cache performance
