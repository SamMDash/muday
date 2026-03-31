import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/design/ethiopian_patterns.dart';

final giftCardsProvider = Provider<List<Map<String, dynamic>>>((ref) {
  // Replace with actual logic to fetch gift cards
  return [];
});

class GiftCardsScreen extends ConsumerWidget {
  const GiftCardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final giftCards = ref.watch(giftCardsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gift Cards'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body:
          giftCards.isEmpty
              ? Center(
                child: CustomPaint(
                  painter: TibebPatternPainter(
                    patternColor: AppDesignSystem.primary.withValues(alpha: 0.1),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.card_giftcard,
                          size: 64,
                          color: AppDesignSystem.primary,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'GIFT CARDS',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          "You don't have any gift cards associated with your account.",
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16, color: Colors.black54),
                        ),
                        const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: () {},
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppDesignSystem.primary,
                          foregroundColor: Colors.black, // Dark text on gold
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 14,
                          ),
                        ),
                        child: const Text(
                          'Purchase a gift card',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
            : ListView.builder(
                padding: const EdgeInsets.all(16.0),
                itemCount: giftCards.length,
                itemBuilder: (context, index) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 16.0),
                    child: Container(
                      height: 100,
                      color: Colors.grey[300], // Placeholder for gift card item
                    ),
                  );
                },
              ),
    );
  }
}
