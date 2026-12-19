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
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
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
                                  padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.getResponsivePadding(context).left, vertical: 24),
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
              child: Icon(
                Icons.card_giftcard_rounded,
                color: Theme.of(context).colorScheme.primary,
                size: 48,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              'SHARE THE TREASURE',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Theme.of(context).colorScheme.onSurface,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              "You don't have any gift cards yet. Surprise someone with an Ethiopian cultural gift.",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGiftCardItem(BuildContext context, Map<String, dynamic> card) {
    return Container(
      height: 120,
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Center(
        child: Icon(Icons.card_giftcard, color: Theme.of(context).colorScheme.primary, size: 36),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      leading: IconButton(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
      ),
      centerTitle: true,
      title: Text(
        'GIFT CARDS',
        style: AppDesignSystem.titleMedium.copyWith(
          color: Theme.of(context).colorScheme.onSurface,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}
