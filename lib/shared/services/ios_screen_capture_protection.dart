import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Flutter-side bridge for iOS screen capture monitoring.
///
/// iOS does not expose a public API to stop screenshots outright. Instead, we
/// listen to `UIScreen.main.isCaptured` updates from native code and let the UI
/// react by hiding sensitive content whenever active capture is detected.
class IOSScreenCaptureProtection {
  static const String _channelName = 'zemen/ios_screen_capture_protection';
  static const EventChannel _eventChannel = EventChannel(_channelName);
  static const MethodChannel _methodChannel = MethodChannel(_channelName);

  static final StreamController<bool> _controller = StreamController<bool>.broadcast(
    onListen: _startListening,
    onCancel: _stopListening,
  );

  static StreamSubscription<dynamic>? _nativeSubscription;
  static bool _isListening = false;
  static bool _lastKnownState = false;

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// Emits the current capture state and future updates on iOS.
  ///
  /// On non-iOS platforms the stream stays false so Android behavior is not
  /// changed by this protection layer.
  static Stream<bool> get isCaptured {
    if (!isSupported) {
      return const Stream<bool>.value(false);
    }

    return _controller.stream;
  }

  static bool get lastKnownState => _lastKnownState;

  static Future<void> _startListening() async {
    if (_isListening || !isSupported) {
      return;
    }

    _isListening = true;

    try {
      // Ask native code for the current state immediately so the first event
      // reflects the active capture condition as soon as the stream starts.
      _emit(await currentCaptureState());

      _nativeSubscription = _eventChannel.receiveBroadcastStream().listen(
        (event) {
          _emit(event == true);
        },
        onError: (Object error, StackTrace stackTrace) {
          debugPrint('iOS capture protection stream error: $error');
          _emit(false);
        },
        cancelOnError: false,
      );
    } catch (error) {
      debugPrint('iOS capture protection initialization failed: $error');
      _emit(false);
    }
  }

  static Future<void> _stopListening() async {
    await _nativeSubscription?.cancel();
    _nativeSubscription = null;
    _isListening = false;
  }

  static void _emit(bool value) {
    _lastKnownState = value;
    if (!_controller.isClosed) {
      _controller.add(value);
    }
  }

  /// Returns the current capture state on iOS.
  static Future<bool> currentCaptureState() async {
    if (!isSupported) {
      return false;
    }

    try {
      final value = await _methodChannel.invokeMethod<bool>(
        'currentCaptureState',
      );
      return value ?? false;
    } on MissingPluginException catch (error) {
      debugPrint('iOS capture protection channel unavailable: $error');
      return false;
    } on PlatformException catch (error) {
      debugPrint('iOS capture protection platform error: $error');
      return false;
    } catch (error) {
      debugPrint('iOS capture protection current-state error: $error');
      return false;
    }
  }

  /// Refreshes the stream with the latest native state.
  static Future<void> refresh() async {
    if (!isSupported) {
      _emit(false);
      return;
    }

    _emit(await currentCaptureState());
  }
}