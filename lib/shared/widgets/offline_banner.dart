import 'package:flutter/material.dart';
import 'package:zemen/core/sync/connectivity_handler.dart';

class OfflineBanner extends StatefulWidget {
  const OfflineBanner({super.key});

  @override
  State<OfflineBanner> createState() => _OfflineBannerState();
}

class _OfflineBannerState extends State<OfflineBanner> {
  Future<void> _handleRetry() async {
    try {
      await ConnectivityHandler.instance.initialize();
      if (!mounted) return;
      ScaffoldMessenger.of(context).clearMaterialBanners();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final offlineDuration = ConnectivityHandler.instance.offlineDurationSeconds;

    final subtitle = offlineDuration == null
        ? 'No internet connection.'
        : 'Offline for ${_formatDuration(offlineDuration)}.';

    return MaterialBanner(
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'You are offline',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 4),
          Text(subtitle),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _handleRetry,
          child: const Text('Retry'),
        ),
      ],
      backgroundColor: Colors.orange.shade700,
      padding: const EdgeInsets.all(12),
    );
  }

  String _formatDuration(int seconds) {
    if (seconds < 60) return '${seconds}s';
    final mins = seconds ~/ 60;
    if (mins < 60) return '${mins}m';
    final hours = mins ~/ 60;
    return '${hours}h';
  }
}
