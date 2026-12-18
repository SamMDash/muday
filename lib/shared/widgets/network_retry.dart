import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';

class NetworkRetry extends StatelessWidget {
  final String title;
  final String? message;
  final VoidCallback onRetry;
  final String retryLabel;

  const NetworkRetry({
    super.key,
    required this.onRetry,
    this.title = 'Connection problem',
    this.message,
    this.retryLabel = 'Retry',
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off, size: 64, color: AppDesignSystem.warmGold.withValues(alpha: 0.9)),
            const SizedBox(height: 12),
            Text(title, style: AppDesignSystem.titleMedium.copyWith(fontWeight: FontWeight.w800)),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(message!, style: AppDesignSystem.bodyMedium.copyWith(color: AppDesignSystem.warmBrown.withValues(alpha: 0.7)), textAlign: TextAlign.center),
            ],
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(retryLabel),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppDesignSystem.warmGold,
                foregroundColor: Colors.black87,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
