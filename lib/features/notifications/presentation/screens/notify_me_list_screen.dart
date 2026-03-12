import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final notifyMeListProvider = Provider<List<Map<String, dynamic>>>((ref) {
  // Replace with actual logic to fetch the notify-me list
  return [
    {
      'image': 'https://via.placeholder.com/150',
      'name': 'Citrus Grove Ruffle Maxi Skirt Set - Olive',
      'price': '€47.95',
      'size': 'M',
      'requestedDate': 'May 31, 2025',
    },
    {
      'image': 'https://via.placeholder.com/150',
      'name': 'Simone Cuffed Cropped Blazer - Black',
      'price': '€42.95',
      'size': 'M',
      'requestedDate': 'May 31, 2025',
    },
  ];
});

class NotifyMeListScreen extends ConsumerWidget {
  const NotifyMeListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifyMeList = ref.watch(notifyMeListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notify Me List'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body:
          notifyMeList.isEmpty
              ? const Center(
                child: Text(
                  "You don’t have anything on your list yet. Start building your list and explore the styles that will be available soon.",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Colors.black54),
                ),
              )
              : ListView.builder(
                padding: const EdgeInsets.all(16.0),
                itemCount: notifyMeList.length,
                itemBuilder: (context, index) {
                  final item = notifyMeList[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 16.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Image.network(
                          item['image'],
                          width: 100,
                          height: 100,
                          fit: BoxFit.cover,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item['name'],
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(item['price']),
                              const SizedBox(height: 8),
                              Text('Size: ${item['size']}'),
                              const SizedBox(height: 8),
                              Text('Requested on ${item['requestedDate']}'),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () {
                            // Add logic to remove item from the list
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),
    );
  }
}
