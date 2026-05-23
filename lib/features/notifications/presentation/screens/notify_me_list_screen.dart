import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';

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
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Background Pattern Layer
          Positioned.fill(
            child: Image.asset(
              'assets/images/ethiopian_pattern_bg.jpg',
              fit: BoxFit.cover,
            ),
          ),

          // Gradient Veil for readability
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppDesignSystem.warmCream.withValues(alpha: 0.85),
                    AppDesignSystem.warmCream.withValues(alpha: 0.95),
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                _buildAppBar(context),
                Expanded(
                  child: notifyMeList.isEmpty
                      ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24.0),
                          child: Text(
                            "You don’t have anything on your list yet. Start building your list and explore the styles that will be available soon.",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16, 
                              color: AppDesignSystem.warmBrown,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      )
                      : ListView.builder(
                        padding: const EdgeInsets.all(16.0),
                        itemCount: notifyMeList.length,
                        itemBuilder: (context, index) {
                          final item = notifyMeList[index];
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 16.0),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.4),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ClipRRect(
                                      borderRadius: const BorderRadius.only(
                                        topLeft: Radius.circular(12),
                                        bottomLeft: Radius.circular(12),
                                      ),
                                      child: Image.network(
                                        item['image'],
                                        width: 100,
                                        height: 100,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 12.0),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item['name'],
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                                color: AppDesignSystem.warmBrown,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              item['price'],
                                              style: TextStyle(
                                                color: AppDesignSystem.warmGold,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Size: ${item['size']}',
                                              style: TextStyle(
                                                color: AppDesignSystem.warmBrown.withValues(alpha: 0.6),
                                                fontSize: 12,
                                              ),
                                            ),
                                            Text(
                                              'Requested on ${item['requestedDate']}',
                                              style: TextStyle(
                                                color: AppDesignSystem.warmBrown.withValues(alpha: 0.5),
                                                fontSize: 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, color: AppDesignSystem.error, size: 20),
                                      onPressed: () {
                                        // Add logic to remove item from the list
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.4),
            border: Border(
              bottom: BorderSide(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppDesignSystem.warmBrown, size: 20),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Text(
              'Notify Me List',
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.warmBrown,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
