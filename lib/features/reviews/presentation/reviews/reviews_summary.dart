import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';

class ReviewsSummary extends StatelessWidget {
  final double rating;
  final int reviewCount;
  final VoidCallback onWriteReviewPressed;
  final bool compact;

  const ReviewsSummary({super.key, required this.rating, required this.reviewCount,
    required this.onWriteReviewPressed, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final scoreStyle = (compact ? AppDesignSystem.titleLarge : AppDesignSystem.headlineMedium)
      .copyWith(fontWeight: FontWeight.w700, color: AppDesignSystem.heading, height: 1);
    final countLabel = reviewCount.toString() + (reviewCount == 1 ? ' review' : ' reviews');
    return Container(
      padding: EdgeInsets.all(compact ? 13 : 17),
      decoration: BoxDecoration(color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppDesignSystem.border.withValues(alpha: .7))),
      child: Row(children: [
        Container(width: compact ? 50 : 60, height: compact ? 50 : 60,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: AppDesignSystem.primary.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(13)),
          child: Text(rating > 0 ? rating.toStringAsFixed(1) : '—', style: scoreStyle)),
        const SizedBox(width: 11),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: List.generate(5, (i) => Icon(
            i < rating.round() ? Icons.star_rounded : Icons.star_outline_rounded,
            color: const Color(0xFFE0A33C), size: compact ? 15 : 17))),
          const SizedBox(height: 4),
          Text(reviewCount == 0 ? 'Be the first to review' : countLabel,
            style: AppDesignSystem.bodySmall.copyWith(color: AppDesignSystem.onSurfaceVariant)),
        ])),
        const SizedBox(width: 6),
        OutlinedButton(onPressed: onWriteReviewPressed,
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            side: BorderSide(color: AppDesignSystem.border),
            foregroundColor: AppDesignSystem.heading,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            textStyle: AppDesignSystem.labelSmall.copyWith(fontWeight: FontWeight.w700)),
          child: const Text('Write review')),
      ]),
    );
  }
}
