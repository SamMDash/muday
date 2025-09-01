import 'package:flutter/material.dart';
import 'package:zemen/features/notifications/services/push_notification_service.dart';

class PushNotificationsScreen extends StatefulWidget {
  const PushNotificationsScreen({super.key});

  @override
  State<PushNotificationsScreen> createState() => _PushNotificationsScreenState();
}

class _PushNotificationsScreenState extends State<PushNotificationsScreen> {
  final PushNotificationService _notificationService = PushNotificationService.instance;
  Map<String, bool> _preferences = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final preferences = await _notificationService.getNotificationPreferences();
      setState(() {
        _preferences = preferences;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading preferences: $e')),
        );
      }
    }
  }

  Future<void> _updatePreference(String type, bool value) async {
    try {
      await _notificationService.updateNotificationPreference(type, value);
      setState(() {
        _preferences[type] = value;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              value 
                ? 'Enabled ${_getPreferenceTitle(type)} notifications'
                : 'Disabled ${_getPreferenceTitle(type)} notifications'
            ),
            backgroundColor: value ? Colors.green : Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating preference: $e')),
        );
      }
    }
  }

  String _getPreferenceTitle(String type) {
    switch (type) {
      case 'order_updates':
        return 'Order Updates';
      case 'inventory_alerts':
        return 'Inventory Alerts';
      case 'promotions':
        return 'Promotions';
      case 'general':
        return 'General Notifications';
      default:
        return type;
    }
  }

  String _getPreferenceDescription(String type) {
    switch (type) {
      case 'order_updates':
        return 'Get notified about your order status changes';
      case 'inventory_alerts':
        return 'Receive alerts when items are back in stock';
      case 'promotions':
        return 'Stay updated on exclusive deals and offers';
      case 'general':
        return 'Receive general app notifications';
      default:
        return 'Manage this notification type';
    }
  }

  IconData _getPreferenceIcon(String type) {
    switch (type) {
      case 'order_updates':
        return Icons.local_shipping;
      case 'inventory_alerts':
        return Icons.inventory;
      case 'promotions':
        return Icons.local_offer;
      case 'general':
        return Icons.notifications;
      default:
        return Icons.notifications;
    }
  }

  @override
  Widget build(BuildContext context) {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Push Notifications'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _notificationService.isInitialized 
                              ? Icons.check_circle 
                              : Icons.error,
                            color: _notificationService.isInitialized 
                              ? Colors.green 
                              : Colors.red,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _notificationService.isInitialized
                              ? 'Push notifications are enabled'
                              : 'Push notifications unavailable',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _notificationService.isInitialized
                          ? 'You can customize your notification preferences below'
                          : 'Please check your notification permissions',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              if (_notificationService.isInitialized) ...[
                Text(
                  'Notification Categories',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                
                // Order Updates
                Card(
                  child: SwitchListTile(
                    secondary: Icon(_getPreferenceIcon('order_updates')),
                    title: Text(_getPreferenceTitle('order_updates')),
                    subtitle: Text(_getPreferenceDescription('order_updates')),
                    value: _preferences['order_updates'] ?? false,
                    onChanged: (value) => _updatePreference('order_updates', value),
                  ),
                ),
                
                // Inventory Alerts
                Card(
                  child: SwitchListTile(
                    secondary: Icon(_getPreferenceIcon('inventory_alerts')),
                    title: Text(_getPreferenceTitle('inventory_alerts')),
                    subtitle: Text(_getPreferenceDescription('inventory_alerts')),
                    value: _preferences['inventory_alerts'] ?? false,
                    onChanged: (value) => _updatePreference('inventory_alerts', value),
                  ),
                ),
                
                // Promotions
                Card(
                  child: SwitchListTile(
                    secondary: Icon(_getPreferenceIcon('promotions')),
                    title: Text(_getPreferenceTitle('promotions')),
                    subtitle: Text(_getPreferenceDescription('promotions')),
                    value: _preferences['promotions'] ?? false,
                    onChanged: (value) => _updatePreference('promotions', value),
                  ),
                ),
                
                // General Notifications
                Card(
                  child: SwitchListTile(
                    secondary: Icon(_getPreferenceIcon('general')),
                    title: Text(_getPreferenceTitle('general')),
                    subtitle: Text(_getPreferenceDescription('general')),
                    value: _preferences['general'] ?? false,
                    onChanged: (value) => _updatePreference('general', value),
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Actions
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.clear_all),
                        title: const Text('Clear All Notifications'),
                        subtitle: const Text('Remove all pending notifications'),
                        onTap: () async {
                          await _notificationService.clearAllNotifications();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('All notifications cleared'),
                                backgroundColor: Colors.green,
                              ),
                            );
                          }
                        },
                      ),
                      
                      if (_notificationService.fcmToken != null) ...[
                        const Divider(),
                        ExpansionTile(
                          leading: const Icon(Icons.info),
                          title: const Text('Device Token'),
                          subtitle: const Text('For debugging purposes'),
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: SelectableText(
                                _notificationService.fcmToken ?? '',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ] else ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        const Icon(Icons.notifications_off, size: 48),
                        const SizedBox(height: 16),
                        Text(
                          'Notifications Not Available',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Please check your device settings to enable notifications for this app.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () async {
                            await _notificationService.initialize();
                            await _loadPreferences();
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
    );
  }
}
