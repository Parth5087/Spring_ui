// Paste this class at the end of AppDelegate.swift.
// Add "import CoreMotion" at the top of that file.
//
// In didFinishLaunching (older template):
//   TiltStream.register(with: self)
// In didInitializeImplicitFlutterEngine (newer template):
//   TiltStream.register(with: engineBridge.pluginRegistry)

final class TiltStream: NSObject, FlutterStreamHandler {
  private let motion = CMMotionManager()
  private static let shared = TiltStream()

  static func register(with registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "TiltStream") else { return }
    FlutterEventChannel(name: "app/tilt", binaryMessenger: registrar.messenger())
      .setStreamHandler(shared)
  }

  func onListen(withArguments arguments: Any?,
                eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    guard motion.isAccelerometerAvailable else { return nil }
    motion.accelerometerUpdateInterval = 1.0 / 50.0
    motion.startAccelerometerUpdates(to: .main) { data, _ in
      guard let a = data?.acceleration else { return }
      // Match Android units and direction.
      events([-a.x * 9.81, -a.y * 9.81])
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    motion.stopAccelerometerUpdates()
    return nil
  }
}
