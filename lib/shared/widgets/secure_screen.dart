import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:zemen/shared/services/ios_screen_capture_protection.dart';

/// Wrap sensitive pages with this widget to hide their contents during active
/// iOS screen capture.
///
/// iOS cannot be forced to block the screenshot button through public APIs, so
/// this widget listens to capture state and replaces the visible Flutter UI
/// with a full-screen opaque black overlay when capture is active.
class SecureScreen extends StatefulWidget {
  const SecureScreen({
    super.key,
    required this.child,
    this.overlayColor = Colors.black,
  });

  final Widget child;
  final Color overlayColor;

  @override
  State<SecureScreen> createState() => _SecureScreenState();
}

class _SecureScreenState extends State<SecureScreen>
    with WidgetsBindingObserver {
  StreamSubscription<bool>? _subscription;
  bool _isCaptured = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    if (IOSScreenCaptureProtection.isSupported) {
      _isCaptured = IOSScreenCaptureProtection.lastKnownState;
      _subscription = IOSScreenCaptureProtection.isCaptured.listen((captured) {
        if (!mounted) {
          return;
        }

        setState(() {
          _isCaptured = captured;
        });
      });

      unawaited(IOSScreenCaptureProtection.refresh());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        IOSScreenCaptureProtection.isSupported) {
      unawaited(IOSScreenCaptureProtection.refresh());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!IOSScreenCaptureProtection.isSupported || kIsWeb) {
      return widget.child;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          ignoring: _isCaptured,
          child: widget.child,
        ),
        if (_isCaptured)
          Positioned.fill(
            child: Semantics(
              hidden: true,
              child: ColoredBox(
                color: widget.overlayColor,
                child: const SizedBox.expand(),
              ),
            ),
          ),
      ],
    );
  }
}