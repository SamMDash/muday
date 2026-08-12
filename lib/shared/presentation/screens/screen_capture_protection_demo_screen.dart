import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/shared/widgets/secure_screen.dart';

/// Simple verification screen for iOS capture protection.
///
/// Open this screen on a real iPhone, start screen recording or AirPlay
/// mirroring, and the secure area should turn fully black while capture is
/// active.
class ScreenCaptureProtectionDemoScreen extends StatelessWidget {
  const ScreenCaptureProtectionDemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: AppBar(
        title: const Text('Screen Capture Protection'),
        backgroundColor: AppDesignSystem.background,
      ),
      body: SafeArea(
        child: SecureScreen(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppDesignSystem.warmBrown.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppDesignSystem.warmBrown.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sensitive Content Demo',
                        style: AppDesignSystem.headlineSmall.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'This content is wrapped in SecureScreen. When you start iPhone screen recording, AirPlay, or mirroring, the page should become fully black.',
                        style: AppDesignSystem.bodyMedium,
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          _buildMetricCard('Balance', 'ETB 24,500'),
                          const SizedBox(width: 12),
                          _buildMetricCard('Orders', '128'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'How to test',
                  style: AppDesignSystem.titleLarge.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  '1. Open Control Center on a real iPhone.\n2. Start screen recording or AirPlay mirroring.\n3. The content above should be replaced by a black screen.\n4. Stop capture and the content should return automatically.',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMetricCard(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppDesignSystem.labelMedium),
            const SizedBox(height: 6),
            Text(
              value,
              style: AppDesignSystem.titleMedium.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}