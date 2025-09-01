import 'dart:async';
import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:http/http.dart' as http;
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/core/services/database/database_service.dart';
import 'package:logger/logger.dart';
import 'package:zemen/app/config/config.dart';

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
  final _baseUrl = ApiConfig.baseUrl;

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

      // After sync, download latest data from server
      await _downloadLatestData();

      log('Synchronization completed');
    } catch (e) {
      log('Error during synchronization: $e');
    } finally {
      _isSyncing = false;
    }
  }

  // Process a single sync operation
  Future<bool> _processSyncOperation(Map<String, dynamic> operation) async {
    final url = Uri.parse('$_baseUrl${operation['endpoint']}');
    final method = operation['method'];
    final headers = Map<String, String>.from(operation['headers'] ?? {});

    // Add default headers if not present
    if (!headers.containsKey('Content-Type')) {
      headers['Content-Type'] = 'application/json';
    }

    http.Response response;

    try {
      switch (method) {
        case 'GET':
          response = await http.get(url, headers: headers);
          break;
        case 'POST':
          final body =
              operation['data'] != null ? jsonEncode(operation['data']) : null;
          response = await http.post(url, headers: headers, body: body);
          break;
        case 'PUT':
          final body =
              operation['data'] != null ? jsonEncode(operation['data']) : null;
          response = await http.put(url, headers: headers, body: body);
          break;
        case 'DELETE':
          response = await http.delete(url, headers: headers);
          break;
        default:
          log('Unsupported method: $method');
          return false;
      }

      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (e) {
      log('Error during API call: $e');
      return false;
    }
  }

  // Download latest data from server
  Future<void> _downloadLatestData() async {
    try {
      // Get products
      final productsResponse = await http.get(
        Uri.parse('${ApiConfig.productsUrl}?limit=50'),
      );

      if (productsResponse.statusCode == 200) {
        final jsonResponse = json.decode(productsResponse.body);

        // Handle both formats of API response
        List<dynamic> productsList;
        if (jsonResponse is List) {
          productsList = jsonResponse;
        } else if (jsonResponse is Map &&
            jsonResponse.containsKey('products')) {
          productsList = jsonResponse['products'] as List;
        } else {
          log('Unexpected product response format');
          return;
        }

        // Create Product objects and save to local DB
        final products =
            productsList.map((item) {
              return Product.fromJson(item);
            }).toList();

        await DatabaseService.instance.saveProducts(products);
        log(
          'Downloaded and saved ${products.length} products to local database',
        );
      } else {
        log('Failed to download products: ${productsResponse.statusCode}');
      }

      // You can add more data types to download here, like categories, etc.
    } catch (e) {
      log('Error downloading latest data: $e');
    }
  }
}
