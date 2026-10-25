import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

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
                  child: WebLayout.isDesktopWeb(context)
                      ? SingleChildScrollView(
                          child: Column(
                            children: [
                              WebLayout.constrain(
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
                                  child: giftCards.isEmpty
                                      ? _buildEmptyState(context)
                                      : Center(
                                          child: ConstrainedBox(
                                            constraints: const BoxConstraints(maxWidth: 880),
                                            child: Column(
                                              children: giftCards.map((c) => _buildGiftCardItem(context, c)).toList(),
                                            ),
                                          ),
                                        ),
                                ),
                              ),
                              const WebFooter(),
                            ],
                          ),
                        )
                      : giftCards.isEmpty
                          ? _buildEmptyState(context)
                          : ListView.builder(
                              padding: const EdgeInsets.all(20.0),
                              itemCount: giftCards.length,
                              itemBuilder: (context, index) {
                                return _buildGiftCardItem(context, giftCards[index]);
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

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
                border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.2), width: 2),
              ),
              child: const Icon(
                Icons.card_giftcard_rounded,
                color: AppDesignSystem.warmGold,
                size: 48,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              'SHARE THE TREASURE',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: AppDesignSystem.warmBrown,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              "You don't have any gift cards yet. Surprise someone with an Ethiopian cultural gift.",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: AppDesignSystem.warmBrown.withValues(alpha: 0.7),
                fontWeight: FontWeight.w500,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: 240,
              child: ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppDesignSystem.warmGold,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  elevation: 2,
                  shadowColor: AppDesignSystem.warmGold.withValues(alpha: 0.3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'PURCHASE GIFT CARD',
                  style: TextStyle(
                    fontSize: 14, 
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGiftCardItem(BuildContext context, Map<String, dynamic> card) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            height: 120,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
            ),
            child: const Center(
              child: Icon(Icons.card_giftcard, color: AppDesignSystem.warmGold, size: 40),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.transparent,
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppDesignSystem.warmBrown, size: 20),
            ),
            centerTitle: true,
            title: Text(
              'GIFT CARDS',
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.warmBrown,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.0,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
