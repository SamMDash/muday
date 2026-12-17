import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/sync/connectivity_handler.dart';

/// Compact offline status banner used by the native app shell.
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

    if (!ConnectivityHandler.instance.isOnline) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No network connection detected. Please try again.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    // When connectivity is restored, the shell's connectivity provider
    // rebuilds and removes this banner automatically.
  }

  @override
  Widget build(BuildContext context) {
    final offlineDuration = ConnectivityHandler.instance.offlineDurationSeconds;
    final subtitle = offlineDuration == null
        ? 'Showing available cached data.'
        : 'Offline for ${_formatDuration(offlineDuration)}.';

    return Material(
      color: AppDesignSystem.warningContainer,
      child: SafeArea(
        bottom: false,
        child: Semantics(
          container: true,
          liveRegion: true,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 8, 6),
            child: Row(
              children: [
                Icon(Icons.cloud_off, color: AppDesignSystem.onSurface, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Offline mode',
                        style: TextStyle(
                          color: AppDesignSystem.onSurface,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: AppDesignSystem.onSurface,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _checking ? null : _handleRetry,
                  style: TextButton.styleFrom(
                    foregroundColor: AppDesignSystem.onSurface,
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  child: _checking
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppDesignSystem.onSurface,
                          ),
                        )
                      : const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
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
