import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/core/services/database/database_service.dart';
import 'package:logger/logger.dart';

class SyncService {
  static final SyncService _instance = SyncService._internal();
  static SyncService get instance => _instance;

  final logger = Logger();

  // Log method to print messages
  void log(String message) {
    logger.i('[SyncService] $message');
  }

  SyncService._internal();

  final _connectivity = Connectivity();
  StreamSubscription? _connectivitySubscription;

  bool _isSyncing = false;
  final _maxRetries = 3;

  // Initialize the sync service
  Future<void> init() async {
    // Listen for connectivity changes
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen((
      results,
    ) {
      if (!results.contains(ConnectivityResult.none)) {
        _performSync();
      }
    });

    // Check connection and sync on startup
    final connectivityResults = await _connectivity.checkConnectivity();
    if (!connectivityResults.contains(ConnectivityResult.none)) {
      _performSync();
    }
  }

  // Dispose the sync service
  void dispose() {
    _connectivitySubscription?.cancel();
  }

  // Trigger sync manually
  Future<void> sync() async {
    return _performSync();
  }

  // Perform the actual synchronization
  Future<void> _performSync() async {
    if (_isSyncing) return;

    _isSyncing = true;
    log('Starting synchronization...');

    try {
      final pendingOperations =
          await DatabaseService.instance.getPendingSyncOperations();
      log('Found ${pendingOperations.length} pending operations');

      for (final operation in pendingOperations) {
        try {
          final success = await _processSyncOperation(operation);

          if (success) {
            await DatabaseService.instance.removeSyncOperation(operation['id']);
            log(
              'Successfully processed operation: ${operation['endpoint']} ${operation['method']}',
            );
          } else {
            final retries = operation['retries'] + 1;
            if (retries >= _maxRetries) {
              log('Max retries reached for operation: ${operation['id']}');
              await DatabaseService.instance.removeSyncOperation(
                operation['id'],
              );
            } else {
              await DatabaseService.instance.incrementSyncRetryCount(
                operation['id'],
              );
              log(
                'Incremented retry count for operation: ${operation['id']} to $retries',
              );
            }
          }
        } catch (e) {
          log('Error processing sync operation: $e');
          await DatabaseService.instance.incrementSyncRetryCount(
            operation['id'],
          );
        }
      }

      // After sync, download latest data from Supabase
      await _downloadLatestData();

      log('Synchronization completed');
    } catch (e) {
      log('Error during synchronization: $e');
    } finally {
      _isSyncing = false;
    }
  }

  // Process a single sync operation using Supabase
  Future<bool> _processSyncOperation(Map<String, dynamic> operation) async {
    final supabase = Supabase.instance.client;
    final endpoint = operation['endpoint'] as String;
    final method = operation['method'];
    final data = operation['data'] as Map<String, dynamic>?;

    try {
      // Map legacy endpoints to Supabase tables
      String table = '';
      if (endpoint.contains('/products')) {
        table = 'products';
      } else if (endpoint.contains('/orders')) {
        table = 'orders';
      } else if (endpoint.contains('/users')) {
        table = 'users';
      } else if (endpoint.contains('/discounts')) {
        table = 'discounts';
      }
      
      if (table.isEmpty) {
        log('Unknown endpoint for sync: $endpoint');
        return false;
      }

      switch (method) {
        case 'POST':
        case 'PUT':
        case 'PATCH':
          await supabase.from(table).upsert(data!);
          break;
        case 'DELETE':
          final id = data?['id'] ?? data?['_id'];
          if (id == null) {
            log('No ID found for DELETE operation');
            return false;
          }
          await supabase.from(table).delete().eq('id', id);
          break;
        default:
          log('Unsupported method for Supabase sync: $method');
          return false;
      }

      return true;
    } catch (e) {
      log('Error during Supabase sync operation: $e');
      return false;
    }
  }

  // Download latest data from Supabase
  Future<void> _downloadLatestData() async {
    try {
      final supabase = Supabase.instance.client;
      final response = await supabase
          .from('products')
          .select()
          .limit(50);

      final List<dynamic> productsList = response;
      
      // Create Product objects and save to local DB
      final products = productsList.map((item) {
        return Product.fromJson(item);
      }).toList();

      await DatabaseService.instance.saveProducts(products);
      log('Downloaded and saved ${products.length} products to local database');
    } catch (e) {
      log('Error downloading latest data from Supabase: $e');
    }
  }
}
