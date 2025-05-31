import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final notificationsProvider = Provider<List<Map<String, String>>>((ref) {
  // Replace this with your actual logic to fetch notifications
  return [];
});

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(notificationsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: notifications.isEmpty
          ? const Center(
              child: Text(
                "You don't have any notifications yet\nAs soon as you get notifications, they will appear here!",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            )
          : ListView.builder(
              itemCount: notifications.length,
              itemBuilder: (context, index) {
                final notification = notifications[index];
                return ListTile(
                  title: Text(notification['title']!),
                  subtitle: Text(notification['message']!),
                  trailing: Text(notification['time']!),
                  tileColor: Colors.yellow[100],
                );
              },
            ),
    );
  }
}
