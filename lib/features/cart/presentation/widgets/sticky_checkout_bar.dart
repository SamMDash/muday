import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';

/// Non-interactive notice explaining the current seller-contact cart flow.
class StickyCheckoutBar extends StatelessWidget {
  const StickyCheckoutBar({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = Theme.of(context).colorScheme.onSurface;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.88),
            border: Border(
              top: BorderSide(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.24),
                width: 1,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.05),
                blurRadius: 10,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppDesignSystem.warmGold.withValues(alpha: isDark ? 0.16 : 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppDesignSystem.warmGold.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.chat_bubble_outline_rounded, color: textColor),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'No in-app checkout. Contact each seller directly to agree on payment and delivery.',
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
        ),
      ),
    );
  }
}
