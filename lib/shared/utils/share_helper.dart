import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:zemen/shared/services/logger_service.dart';

class ShareHelper {
  /// Safely shares text across platforms (Android, iOS/iPad, Web, Desktop)
  /// with automatic sharePositionOrigin calculation and clipboard fallback.
  static Future<void> shareText({
    required BuildContext context,
    required String text,
    String? subject,
    String? title,
    String copiedMessage = 'App link copied to clipboard!',
    String failureMessage = 'Unable to share the app right now. Please try again.',
  }) async {
    Rect? sharePositionOrigin;
    try {
      final box = context.findRenderObject() as RenderBox?;
      if (box != null && box.hasSize) {
        sharePositionOrigin = box.localToGlobal(Offset.zero) & box.size;
      }
    } catch (_) {
      // Ignore render box lookup errors
    }

    if (sharePositionOrigin == null) {
      try {
        final size = MediaQuery.sizeOf(context);
        sharePositionOrigin = Rect.fromLTWH(0, 0, size.width, size.height / 2);
      } catch (_) {
        sharePositionOrigin = const Rect.fromLTWH(0, 0, 100, 100);
      }
    }

    try {
      await SharePlus.instance.share(
        ShareParams(
          text: text,
          subject: subject,
          title: title,
          sharePositionOrigin: sharePositionOrigin,
        ),
      );
    } catch (e, st) {
      LoggerService.logError(
        'Share failed, falling back to clipboard: $e',
        error: e,
        stackTrace: st,
      );
      if (!context.mounted) return;
      try {
        await Clipboard.setData(ClipboardData(text: text));
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(copiedMessage),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      } catch (clipboardError) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(failureMessage),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    }
  }
}
