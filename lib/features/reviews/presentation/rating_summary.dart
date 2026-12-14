import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';

class RatingSummary extends StatelessWidget {
  final double averageRating;
  final int reviewCount;
  final Map<String, int> ratingCounts;
  final double barHeight;
  final Color? barColor;

  const RatingSummary({super.key, required this.averageRating, required this.reviewCount,
    required this.ratingCounts, this.barHeight = 6, this.barColor});

  @override
  Widget build(BuildContext context) {
    final maxCount = ratingCounts.values.fold<int>(0, (max, value) => value > max ? value : max);
    final fill = barColor ?? AppDesignSystem.primary;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppDesignSystem.border.withValues(alpha: .65))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Rating breakdown', style: AppDesignSystem.titleSmall.copyWith(
          color: AppDesignSystem.heading, fontWeight: FontWeight.w700)),
        const SizedBox(height: 11),
        for (int stars = 5; stars >= 1; stars--)
          Padding(padding: const EdgeInsets.only(bottom: 7), child: Row(children: [
            SizedBox(width: 14, child: Text(stars.toString(),
              style: AppDesignSystem.labelSmall.copyWith(color: AppDesignSystem.onSurfaceVariant))),
            const SizedBox(width: 5),
            const Icon(Icons.star_rounded, size: 13, color: Color(0xFFE0A33C)),
            const SizedBox(width: 8),
            Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(minHeight: barHeight,
                value: maxCount == 0 ? 0 : (ratingCounts[stars.toString()] ?? 0) / maxCount,
                backgroundColor: AppDesignSystem.outline.withValues(alpha: .22),
                valueColor: AlwaysStoppedAnimation<Color>(fill)))),
            const SizedBox(width: 9),
            SizedBox(width: 22, child: Text((ratingCounts[stars.toString()] ?? 0).toString(),
              textAlign: TextAlign.end,
              style: AppDesignSystem.labelSmall.copyWith(color: AppDesignSystem.onSurfaceVariant))),
          ])),
      ]),
    );
  }
}
