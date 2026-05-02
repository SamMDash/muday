# Zemen Offline-First Architecture

## Overview

The offline-first system enables Zemen to work seamlessly with or without internet connectivity, providing an instant-loading experience similar to Telegram or WhatsApp.

## Architecture Layers

```
┌─────────────────────────────────────────────┐
│         Presentation (UI / Screens)         │
├─────────────────────────────────────────────┤
│      State Management (Riverpod Providers)  │
├─────────────────────────────────────────────┤
│    Repository Layer (Domain Models)         │
├─────────────────────────────────────────────┤
│  Local Data Layer    │   Remote Data Layer  │
│  (Hive/SQLite + Cache)  (API + HTTP)        │
├─────────────────────────────────────────────┤
│         Connectivity Layer                  │
└─────────────────────────────────────────────┘
```

## Directory Structure

```
lib/
├── core/
│   ├── database/
│   │   ├── app_database.dart         # Main database service
│   │   ├── migrations/               # Schema versions
│   │   └── models/
│   ├── persistence/
│   │   ├── hive_adapters/           # Hive serialization
│   │   ├── local_cache_manager.dart
│   │   └── offline_storage.dart
│   ├── sync/
│   │   ├── sync_manager.dart         # Offline queue & sync
│   │   ├── sync_scheduler.dart       # Background sync
│   │   └── connectivity_handler.dart
│   └── services/
│       └── image_cache_manager.dart  # Image caching
│
├── features/
│   └── [feature]/
│       ├── data/
│       │   ├── datasources/
│       │   │   ├── local_datasource.dart
│       │   │   └── remote_datasource.dart
│       │   ├── repositories/
│       │   │   └── [feature]_repository.dart
│       │   └── models/
│       │       └── [feature]_model.dart
│       └── presentation/
│           ├── providers/
│           └── screens/
│
└── shared/
    ├── models/
    └── services/
```

## Key Components

### 1. Session Management System
- **File**: `lib/features/auth/services/session_manager.dart`
- **Features**:
  - Persistent session using `flutter_secure_storage`
  - Automatic token refresh before expiry
  - Auto-restoration on app launch
  - Clean logout with data clearing

### 2. Database Layer
- **Primary**: SQLite via `sqflite` (already integrated)
- **Tables**: Products, Users, Cart, Wishlist, Orders, SyncQueue, Cache metadata

### 3. Local Cache Manager
- **In-Memory Cache**: Frequently accessed data (5min TTL)
- **Disk Cache**: Shared Preferences + SQLite
- **Expiration Strategy**: Time-based + manual refresh
- **Statistics**: Track cache hit/miss ratios

### 4. Sync Manager
- **Offline Queue**: Persist pending write operations
- **Background Sync**: Upload when connection restored
- **Conflict Resolution**: Server-wins strategy
- **Retry Logic**: Exponential backoff

### 5. Image Cache Manager
- **Local Storage**: `path_provider` + file system
- **HTTP Cache**: `flutter_cache_manager`
- **Cleanup**: Automatic LRU eviction

### 6. Connectivity Layer
- **Network Detection**: `connectivity_plus`
- **Offline Indicator**: Show to user
- **Queue Management**: Queue writes in offline mode
- **Auto-Sync**: Trigger on connection restore

## Data Flow

### Online - Fresh Data
```
UI → Check Local Cache (expired?) → YES → API Fetch → Save Local → UI Update
                                   ↓
                                  NO → Return Cached (background sync)
```

### Offline - Cached Data
```
UI → Local Cache/DB → Return (Offline Indicator) ↔ Queue Writes
```

### Write Operations
```
User Action → Queue in DB → If online: Sync immediately → Update local
           → If offline: Queue & wait → Auto-sync on reconnect
```

## Cache Invalidation Strategy

### Time-Based (TTL)
- **Products**: 24 hours
- **User Profile**: 1 hour
- **User Profile**: 1 hour
- **Search Results**: 30 minutes
- **Cart**: Immediate

### Event-Based
- User logout → Clear all
- Explicit clear cache → Clear except auth
- Pull-to-refresh → Bypass cache

### Server-Driven
- Accept `Cache-Control` headers
- Support `ETag` for conditional requests

## Offline Behavior

### Read Operations
- ✅ Display cached data
- ✅ Show "offline mode" indicator
- ✅ Disable real-time features (reviews, live chat)

### Write Operations
- ✅ Queue in local DB
- ✅ Show optimistic UI updates
- ✅ Mark as pending
- ✅ Retry on reconnect
- ⚠️ Handle conflicts gracefully

### UI Indicators
- **Offline badge**: Top-right corner
- **Pending badges**: On cart/order items
- **Sync status**: In-progress spinner

## Token Management

### Flow
1. **App Start**: Check `flutter_secure_storage` for token
2. **Token Valid**: Restore session, skip login
3. **Token Expired**: Silently refresh
4. **Refresh Fails**: Show login (should be rare)
5. **Logout**: Delete tokens + clear local data

### Token Storage
- Access token: `secure_storage` (15 min exp)
- Refresh token: `secure_storage` (30 day exp)
- Token expiry: `SharedPreferences` (for refresh timing)

## Performance Optimizations

1. **Lazy Loading**: Paginate products (20 items/page)
2. **Image Optimization**: Compress & resize locally
3. **Batch Writes**: Group sync operations
4. **Background Isolate**: Heavy operations in separate thread
5. **Memory Management**: Clear old cache entries periodically

## Edge Cases Handled

1. **Token Expired**: Refresh silently or show login
2. **Corrupted Cache**: Fall back to fresh fetch
3. **Sync Conflict**: Server-wins strategy
4. **Large Download**: Background download manager
5. **Network Switch**: Detect & trigger sync
6. **Device Storage Full**: Delete old cache

## Configuration

```dart
// Cache TTLs (configurable)
const productCacheTtl = Duration(hours: 24);
const profileCacheTtl = Duration(hours: 1);
const searchCacheTtl = Duration(minutes: 30);
const maxSyncRetries = 3;
const syncRetryDelay = Duration(seconds: 5);
```

## Testing Strategy

1. **Unit Tests**: Cache service, sync logic
2. **Integration Tests**: Offline scenarios
3. **E2E Tests**: Full login → browse offline → sync flow
4. **Network Simulation**: Test on poor 2G connections

## Monitoring & Analytics

1. **Cache Hit Rate**: % of requests served from cache
2. **Sync Success Rate**: % of queued items synced
3. **Offline Time**: Track user offline durations
4. **Error Rate**: Categorize failures

## Future Enhancements

1. **Delta Sync**: Only sync changed fields
2. **Selective Sync**: User chooses what to download
3. **Background Download**: Pre-fetch trending items
4. **Local Search**: Full-text search on cached data
5. **Conflict UI**: Manual resolution for conflicts
