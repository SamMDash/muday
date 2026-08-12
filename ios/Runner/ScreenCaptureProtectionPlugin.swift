import Flutter
import UIKit

/// Monitors iOS screen capture using Apple's public UIKit APIs.
///
/// iOS does not provide a public API to fully prevent screenshots, so this
/// plugin watches the capture state instead. It detects active screen recording,
/// AirPlay mirroring, and other system-level capture states via
/// `UIScreen.main.isCaptured` and `UIScreen.capturedDidChangeNotification`.
final class ScreenCaptureProtectionPlugin: NSObject, FlutterPlugin, FlutterStreamHandler, FlutterMethodCallHandler {
  private let channelName = "zemen/ios_screen_capture_protection"
  private var eventSink: FlutterEventSink?
  private var currentCapturedState = false
  private var observerTokens: [NSObjectProtocol] = []

  static func register(with registrar: FlutterPluginRegistrar) {
    let instance = ScreenCaptureProtectionPlugin()
    let eventChannel = FlutterEventChannel(name: instance.channelName, binaryMessenger: registrar.messenger())
    let methodChannel = FlutterMethodChannel(name: instance.channelName, binaryMessenger: registrar.messenger())

    eventChannel.setStreamHandler(instance)
    methodChannel.setMethodCallDelegate(instance, channel: methodChannel)

    instance.startObservingNotifications()
  }

  deinit {
    stopObservingNotifications()
  }

  // MARK: - FlutterStreamHandler

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    eventSink = events
    emitCurrentState(force: true)
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    eventSink = nil
    return nil
  }

  // MARK: - FlutterMethodCallHandler

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "currentCaptureState":
      result(currentCaptureState)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  // MARK: - Notification monitoring

  private func startObservingNotifications() {
    currentCapturedState = computeCurrentCapturedState()

    let center = NotificationCenter.default
    let mainQueue = OperationQueue.main

    observerTokens.append(
      center.addObserver(
        forName: UIScreen.capturedDidChangeNotification,
        object: nil,
        queue: mainQueue
      ) { [weak self] _ in
        self?.emitCurrentState(force: false)
      }
    )

    observerTokens.append(
      center.addObserver(
        forName: UIApplication.didBecomeActiveNotification,
        object: nil,
        queue: mainQueue
      ) { [weak self] _ in
        // Refresh state after foreground transitions so Flutter gets the latest
        // capture value if it changed while the app was inactive.
        self?.emitCurrentState(force: true)
      }
    )

    observerTokens.append(
      center.addObserver(
        forName: UIApplication.willEnterForegroundNotification,
        object: nil,
        queue: mainQueue
      ) { [weak self] _ in
        self?.emitCurrentState(force: true)
      }
    )

    observerTokens.append(
      center.addObserver(
        forName: UIApplication.didEnterBackgroundNotification,
        object: nil,
        queue: mainQueue
      ) { [weak self] _ in
        self?.emitCurrentState(force: true)
      }
    )

    observerTokens.append(
      center.addObserver(
        forName: UIScreen.didConnectNotification,
        object: nil,
        queue: mainQueue
      ) { [weak self] _ in
        self?.emitCurrentState(force: true)
      }
    )

    observerTokens.append(
      center.addObserver(
        forName: UIScreen.didDisconnectNotification,
        object: nil,
        queue: mainQueue
      ) { [weak self] _ in
        self?.emitCurrentState(force: true)
      }
    )
  }

  private func stopObservingNotifications() {
    observerTokens.forEach(NotificationCenter.default.removeObserver)
    observerTokens.removeAll()
  }

  private func emitCurrentState(force: Bool) {
    let newState = computeCurrentCapturedState()
    guard force || newState != currentCapturedState else { return }

    currentCapturedState = newState
    eventSink?(newState)
  }

  private func computeCurrentCapturedState() -> Bool {
    if #available(iOS 11.0, *) {
      // `isCaptured` becomes true for active screen recording, mirroring,
      // AirPlay capture, and other system-managed capture states.
      if UIScreen.main.isCaptured {
        return true
      }

      return UIScreen.screens.contains { $0.isCaptured }
    }

    return false
  }
}