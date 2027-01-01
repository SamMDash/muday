import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/design/muday_brand_tokens.dart';

/// Non-interactive notice explaining the shortlist and direct seller exchange.
class StickyCheckoutBar extends StatelessWidget {
  const StickyCheckoutBar({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = Theme.of(context).colorScheme.onSurface;
    final tint = isDark
        ? MudayBrandTokens.champagne
        : MudayBrandTokens.antiqueGold;

    return Container(
      decoration: BoxDecoration(
        color: tint.withValues(alpha: isDark ? 0.13 : 0.12),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.chat_bubble_outline_rounded, color: textColor),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Your shortlist is not an order. Contact each seller directly to confirm availability and agree on the exchange.',
                        style: AppDesignSystem.bodySmall.copyWith(
                          color: textColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
            ),
          ),
        ),
      ),
    );
  }
}
