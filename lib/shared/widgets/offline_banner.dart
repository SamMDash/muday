import 'package:flutter/material.dart';
import 'package:zemen/core/sync/connectivity_handler.dart';

class OfflineBanner extends StatefulWidget {
  const OfflineBanner({super.key});

  @override
  State<OfflineBanner> createState() => _OfflineBannerState();
}

class _OfflineBannerState extends State<OfflineBanner> {
  bool _checking = false;

  Future<void> _handleRetry() async {
    if (_checking) return;
    setState(() => _checking = true);

    await ConnectivityHandler.instance.refresh();

    if (!mounted) return;
    setState(() => _checking = false);

    if (ConnectivityHandler.instance.isOnline) {
      ScaffoldMessenger.of(context).clearMaterialBanners();
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('No network connection detected. Please try again.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final offlineDuration = ConnectivityHandler.instance.offlineDurationSeconds;

    final subtitle = offlineDuration == null
        ? 'No network connection detected.'
        : 'Offline for ${_formatDuration(offlineDuration)}.';

    return MaterialBanner(
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'You are offline',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(subtitle),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _checking ? null : _handleRetry,
          child: _checking
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Retry'),
        ),
      ],
      backgroundColor: Theme.of(context).colorScheme.errorContainer,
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
