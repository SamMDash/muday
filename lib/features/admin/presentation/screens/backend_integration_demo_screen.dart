import 'package:flutter/material.dart';
import 'package:zemen/core/services/backend_integration_manager.dart';

/// Demo screen to showcase backend integration features
class BackendIntegrationDemoScreen extends StatefulWidget {
  const BackendIntegrationDemoScreen({super.key});

  @override
  State<BackendIntegrationDemoScreen> createState() => _BackendIntegrationDemoScreenState();
}

class _BackendIntegrationDemoScreenState extends State<BackendIntegrationDemoScreen> {
  final BackendIntegrationManager _backendManager = BackendIntegrationManager.instance;
  Map<String, dynamic> _serviceStatus = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadServiceStatus();
  }

  Future<void> _loadServiceStatus() async {
    try {
      final status = await _backendManager.getServiceStatus();
      setState(() {
        _serviceStatus = status;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading service status: $e')),
        );
      }
    }
  }

  Future<void> _testWebSocketConnection() async {
    try {
      if (_backendManager.webSocketService.isConnected) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('WebSocket is already connected!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        await _backendManager.webSocketService.connect();
        await _loadServiceStatus();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('WebSocket connected successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('WebSocket connection failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _testPushNotifications() async {
    try {
      final token = _backendManager.pushNotificationService.fcmToken;
      if (token != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Push notifications are ready!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        await _backendManager.pushNotificationService.initialize();
        await _loadServiceStatus();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Push notifications initialized!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Push notification test failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _testRealTimeInventory() async {
    try {
      // Subscribe to a test product
      const testProductId = 'test-product-123';
      
      final subscription = _backendManager.realtimeInventoryService
          .subscribeToProduct(testProductId);
      
      // Listen for updates (for demo purposes, we'll listen for 5 seconds)
      final timer = Stream.periodic(const Duration(seconds: 1), (i) => i)
          .take(5)
          .listen((_) {});
      
      await timer.asFuture();
      
      // Unsubscribe
      _backendManager.realtimeInventoryService.unsubscribeFromProduct(testProductId);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Real-time inventory test completed!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Real-time inventory test failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildServiceStatusCard(String serviceName, bool isHealthy, String description) {
    return Card(
      child: ListTile(
        leading: Icon(
          isHealthy ? Icons.check_circle : Icons.error,
          color: isHealthy ? Colors.green : Colors.red,
        ),
        title: Text(serviceName),
        subtitle: Text(description),
        trailing: Chip(
          label: Text(
            isHealthy ? 'HEALTHY' : 'OFFLINE',
            style: TextStyle(
              color: isHealthy ? Colors.green : Colors.red,
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: isHealthy 
              ? Colors.green.withOpacity(0.1) 
              : Colors.red.withOpacity(0.1),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Backend Integration Demo'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadServiceStatus,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadServiceStatus,
              child: ListView(
                padding: const EdgeInsets.all(16.0),
                children: [
                  // Overall Status
                  Card(
                    color: _serviceStatus['is_initialized'] == true
                        ? Colors.green.withOpacity(0.1)
                        : Colors.red.withOpacity(0.1),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                _serviceStatus['is_initialized'] == true
                                    ? Icons.check_circle
                                    : Icons.error,
                                color: _serviceStatus['is_initialized'] == true
                                    ? Colors.green
                                    : Colors.red,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Backend Integration Manager',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _serviceStatus['is_initialized'] == true
                                ? 'All backend services are initialized and ready'
                                : 'Backend services are not initialized',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Service Health Status
                  Text(
                    'Service Health Status',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),

                  if (_serviceStatus['service_health'] != null) ...[
                    final Map<String, bool> healthStatus = Map<String, bool>.from(
                      _serviceStatus['service_health'] as Map,
                    );
                    
                    _buildServiceStatusCard(
                      'Offline Storage',
                      healthStatus['offline_storage'] ?? false,
                      'Local database for offline functionality',
                    ),
                    _buildServiceStatusCard(
                      'Analytics Service',
                      healthStatus['analytics'] ?? false,
                      'Firebase Analytics and Crashlytics',
                    ),
                    _buildServiceStatusCard(
                      'API Service',
                      healthStatus['api'] ?? false,
                      'RESTful API communication',
                    ),
                    _buildServiceStatusCard(
                      'GraphQL Service',
                      healthStatus['graphql'] ?? false,
                      'GraphQL client for advanced queries',
                    ),
                    _buildServiceStatusCard(
                      'WebSocket Service',
                      healthStatus['websocket'] ?? false,
                      'Real-time communication',
                    ),
                    _buildServiceStatusCard(
                      'Push Notifications',
                      healthStatus['push_notifications'] ?? false,
                      'Firebase Cloud Messaging',
                    ),
                    _buildServiceStatusCard(
                      'Real-time Inventory',
                      healthStatus['realtime_inventory'] ?? false,
                      'Live product stock updates',
                    ),
                    _buildServiceStatusCard(
                      'Real-time Orders',
                      healthStatus['realtime_orders'] ?? false,
                      'Live order status tracking',
                    ),
                    _buildServiceStatusCard(
                      'Sync Service',
                      healthStatus['sync'] ?? false,
                      'Data synchronization',
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Test Actions
                  Text(
                    'Test Actions',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),

                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.wifi),
                          title: const Text('Test WebSocket Connection'),
                          subtitle: const Text('Connect to real-time services'),
                          trailing: const Icon(Icons.arrow_forward_ios),
                          onTap: _testWebSocketConnection,
                        ),
                        const Divider(),
                        ListTile(
                          leading: const Icon(Icons.notifications),
                          title: const Text('Test Push Notifications'),
                          subtitle: const Text('Verify notification setup'),
                          trailing: const Icon(Icons.arrow_forward_ios),
                          onTap: _testPushNotifications,
                        ),
                        const Divider(),
                        ListTile(
                          leading: const Icon(Icons.inventory),
                          title: const Text('Test Real-time Inventory'),
                          subtitle: const Text('Subscribe to inventory updates'),
                          trailing: const Icon(Icons.arrow_forward_ios),
                          onTap: _testRealTimeInventory,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Additional Info
                  if (_serviceStatus['fcm_token'] != null) ...[
                    Card(
                      child: ExpansionTile(
                        leading: const Icon(Icons.info),
                        title: const Text('FCM Token'),
                        subtitle: const Text('Firebase Cloud Messaging token'),
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: SelectableText(
                              _serviceStatus['fcm_token'] as String,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (_serviceStatus['subscribed_products'] != null) ...[
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.subscriptions),
                        title: const Text('Subscribed Products'),
                        subtitle: Text(
                          'Currently monitoring ${_serviceStatus['subscribed_products']} products',
                        ),
                      ),
                    ),
                  ],

                  if (_serviceStatus['timestamp'] != null) ...[
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.access_time),
                        title: const Text('Last Updated'),
                        subtitle: Text(_serviceStatus['timestamp'] as String),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}