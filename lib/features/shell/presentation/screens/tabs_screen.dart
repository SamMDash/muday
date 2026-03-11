import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/shell/presentation/screens/shell_screen.dart';

/// This class is kept for backward compatibility.
/// It forwards to the new ShellScreen to maintain compatibility with existing code.
class TabsScreen extends ConsumerWidget {
  const TabsScreen({super.key});

  /// Static method to navigate to a specific tab
  static void navigateToTab(BuildContext context, int tabIndex) {
    ShellScreen.navigateToTab(context, tabIndex);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const ShellScreen();
  }
}
