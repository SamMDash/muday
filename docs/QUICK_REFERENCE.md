# Zemen Offline-First - Developer Quick Reference

## 📱 Key Files & Locations

| Component | File Path |
|-----------|-----------|
| Database | `lib/core/database/app_database.dart` |
| Session | `lib/features/auth/services/session_manager.dart` |
| Cache Manager | `lib/core/persistence/local_persistence_manager.dart` |
| Image Cache | `lib/core/persistence/image_cache_manager.dart` |
| Sync Manager | `lib/core/sync/sync_manager.dart` |
| Connectivity | `lib/core/sync/connectivity_handler.dart` |
| Sync Scheduler | `lib/core/sync/sync_scheduler.dart` |
| Initializer | `lib/core/sync/offline_first_initializer.dart` |
| Providers | `lib/shared/providers/offline_providers.dart` |
| UI Widget | `lib/shared/widgets/cache_management_widget.dart` |

## 🔧 Quick Setup (5 minutes)

### 1. Initialize in main.dart
```dart
import 'package:zemen/core/sync/offline_first_initializer.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await OfflineFirstInitializer.initialize(
    httpClient: dioInstance,
  );
  runApp(ProviderScope(child: MyApp()));
}
```

### 2. Check Connectivity in UI
```dart
final isOnline = ref.watch(isOnlineProvider);
```

### 3. Create Repository with Caching
```dart
Future<T> getData() async {
  if (isOnline) return await fetchFromAPI();
  return await getFromCache();
}
```

## 📚 Essential APIs

### Session Management
```dart
final authState = ref.watch(authServiceProvider);
authState.isAuthenticated  // bool
authState.user            // User?
authState.token           // String?

await SessionManager().logout();  // Clear all auth data
```

### Connectivity Monitoring
```dart
final isOnline = ref.watch(isOnlineProvider);
final isOffline = ref.watch(isOfflineProvider);

ConnectivityHandler.instance.addOnlineCallback(onReconnect);
```

### Create a Riverpod Provider
```dart
final myDataProvider = StateNotifierProvider<MyNotifier, MyState>((ref) {
  final connectivity = ref.watch(connectivityStatusProvider);
  return MyNotifier(connectivity);
});
```

### Queue Offline Operation
```dart
await SyncManager.instance.queueOperation(
  endpoint: '/api/endpoint',
  method: 'POST',
  data: {'key': 'value'},
  entityType: 'cart',
  priority: 1,  // High priority
);
```

### Cache Data
```dart
await LocalPersistenceManager.instance.saveWithCache(
  key: 'products_list',
  data: products,
  dataType: 'products',
  ttl: Duration(hours: 24),
);
```

### Precache Images
```dart
await ImageCacheManager.instance.precacheImages(
  ['url1', 'url2', 'url3'],
  skipExisting: true,
);
```

## 🎨 UI Components

### Show Offline Indicator
```dart
if (!isOnline) {
  Padding(
    padding: EdgeInsets.all(8),
    child: Row(
      children: [
        Icon(Icons.cloud_off, color: Colors.red),
        SizedBox(width: 8),
        Text('Offline Mode'),
      ],
    ),
  );
}
```

### Show Pending Sync Badge
```dart
if (pendingCount > 0) {
  Badge(
    label: Text('$pendingCount'),
    child: Icon(Icons.sync),
  );
}
```

### Add Cache Management Screen
```dart
// In settings navigation
ElevatedButton(
  onPressed: () => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => CacheManagementWidget()),
  ),
  child: Text('Manage Cache'),
)
```

## 🗄️ Database Tables

```sql
-- User profiles
user_profile(id, data, lastSynced)

-- Product listings
products(id, data, category, brand, rating)

-- Shopping cart
cart(id, productId, quantity, syncStatus)

-- Wishlist
wishlist(id, productId, syncStatus)

-- Orders
orders(id, data, syncStatus)

-- Pending sync operations
sync_queue(id, endpoint, method, data, priority, retries)

-- Cache metadata
cache_metadata(key, dataType, expiresAt)

-- Image cache
image_cache(id, url, localPath, size)
```

## 🔄 Data Patterns

### Stale-While-Revalidate
```dart
// This returns cached immediately, syncs in background
final data = await getDataStaleWhileRevalidate();
```

### Optimistic Update
```dart
// Update UI immediately
updateLocalData(newValue);
notifyListeners();

// Sync to server
try {
  await syncToServer(newValue);
} catch (e) {
  // On error, queue for retry
  await SyncManager.instance.queueOperation(...);
}
```

### Conflict Resolution (Server-Wins)
```dart
if (localVersion.versionNumber < serverVersion.versionNumber) {
  // Server version is newer
  await updateLocalData(serverVersion);
}
```

## ⚡ Performance Tips

1. **Use pagination** - Load 20-50 items, not all
2. **Precache images** - Download on good connection
3. **Batch sync** - Group operations for API
4. **Set appropriate TTLs**:
   - Products: 24h
   - Profile: 1h
   - Search: 30m
   - Cart: 5m

5. **Clean up regularly**
   ```dart
   await AppDatabase.instance.deleteExpiredCache();
   await ImageCacheManager.instance.cleanupOldImages();
   ```

## 🐛 Common Issues & Fixes

| Issue | Solution |
|-------|----------|
| Cache not updating | Check TTL & invalidation logic |
| Slow sync | Reduce batch size, check network |
| High memory | Increase cleanup frequency |
| Sync failing | Check connectivity, review logs |
| Database locked | Use transactions, reduce concurrency |

## 📊 Monitoring

```dart
// Cache hit rate
final stats = await LocalPersistenceManager.instance.getCacheStats();
print('Hit Rate: ${stats['hitRate']}');

// Pending sync count
final pending = await SyncScheduler.instance.getPendingCount();
print('Pending: $pending');

// Database stats
final dbStats = await AppDatabase.instance.getDatabaseStats();
print('Database: $dbStats');
```

## 🧪 Testing Offline

### Simulate Offline
```dart
// Android: Toggle airplane mode or use DevTools
// iOS: Settings → WiFi & Cellular → Disable both
// Or use network profiler in IDE
```

### Verify Sync Queue
```dart
final pending = await SyncManager.instance.getPendingOperations();
expect(pending, isNotEmpty);
```

### Check Cache
```dart
final cached = await ProductRepository().getFromCache();
expect(cached, isNotNull);
```

## 📝 Logging

```dart
// All services use ModuleLogger
import 'package:zemen/core/utils/app_logger.dart';

final logger = AppLogger.getModuleLogger('MyClass');
logger.d('Debug message');
logger.i('Info message');
logger.w('Warning message');
logger.e('Error message', error: e, stackTrace: st);
```

## 🚀 Common Tasks

### Add New Cacheable Entity
1. Add table in `AppDatabase._createAllTables()`
2. Create model with `.fromJson()` / `.toJson()`
3. Create repository with cache logic
4. Create Riverpod provider
5. Add to UI components

### Queue Manual Sync
```dart
await SyncScheduler.instance.triggerSync();
```

### Clear User Data on Logout
```dart
await AppDatabase.instance.clearAllUserData();
```

### Monitor Performance
```dart
// In main or settings screen
OfflineFirstInitializer.getInitializationChecklist()
    .then(print);
```

---

**💡 Pro Tip**: Always check `isOnline` status before making UI assumptions about data freshness!

**📖 Full Docs**: See `docs/IMPLEMENTATION_GUIDE.md` for complete details
