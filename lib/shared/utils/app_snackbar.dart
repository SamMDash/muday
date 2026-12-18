import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';

/// Centralized SnackBar utility for showing non-stacking, clean, floating snackbars.
/// Calling any method on [AppSnackBar] automatically clears previously queued snackbars
/// so that messages do not stack or remain stuck on screen.
class AppSnackBar {
  /// Displays a non-stacking standard floating snackbar.
  static void show(
    BuildContext context, {
    required String message,
    Duration duration = const Duration(seconds: 2),
    SnackBarAction? action,
    Color? backgroundColor,
    TextStyle? textStyle,
    SnackBarBehavior behavior = SnackBarBehavior.floating,
  }) {
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: textStyle,
        ),
        duration: duration,
        action: action,
        behavior: behavior,
        backgroundColor: backgroundColor,
        dismissDirection: DismissDirection.horizontal,
      ),
    );
  }

  /// Displays an undo snackbar that dismisses previous snackbars and auto-clears.
  static void showUndo(
    BuildContext context, {
    required String message,
    required VoidCallback onUndo,
    String undoLabel = 'Undo',
    Duration duration = const Duration(seconds: 3),
  }) {
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        duration: duration,
        behavior: SnackBarBehavior.floating,
        dismissDirection: DismissDirection.horizontal,
        action: SnackBarAction(
          label: undoLabel,
          textColor: AppDesignSystem.warmGold,
          onPressed: () {
            messenger.hideCurrentSnackBar();
            onUndo();
          },
        ),
      ),
    );
  }

  /// Displays a success snackbar with green accent.
  static void showSuccess(
    BuildContext context, {
    required String message,
    Duration duration = const Duration(seconds: 2),
  }) {
    show(
      context,
      message: message,
      duration: duration,
      backgroundColor: AppDesignSystem.success,
    );
  }

  /// Displays an error snackbar with error accent.
  static void showError(
    BuildContext context, {
    required String message,
    Duration duration = const Duration(seconds: 3),
  }) {
    show(
      context,
      message: message,
      duration: duration,
      backgroundColor: AppDesignSystem.error,
    );
  }

  /// Displays an info / warning snackbar with warmBrown accent.
  static void showInfo(
    BuildContext context, {
    required String message,
    Duration duration = const Duration(seconds: 2),
  }) {
    show(
      context,
      message: message,
      duration: duration,
      backgroundColor: AppDesignSystem.warmBrown,
    );
  }
}
