import Flutter
import UIKit

final class SceneCameraViewFactory: NSObject, FlutterPlatformViewFactory {
    private let messenger: FlutterBinaryMessenger

    init(messenger: FlutterBinaryMessenger) {
        self.messenger = messenger
    }

    func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
        SceneCameraPlatformView(viewId: viewId, args: args, messenger: messenger)
    }

    func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
        FlutterStandardMessageCodec.sharedInstance()
    }
}

/// The scene camera as a page inside Flutter.
/// Channel `video_enhancer_native/scene_camera_<id>`: Dart → native `setActive {active}`, `dispose`; native → Dart `advise {text, capabilities}` (answer: settings map or nil).
final class SceneCameraPlatformView: NSObject, FlutterPlatformView {
    private let controller: SceneCameraViewController
    private let channel: FlutterMethodChannel
    private var tornDown = false

    init(viewId: Int64, args: Any?, messenger: FlutterBinaryMessenger) {
        let labels = (args as? [String: Any])?.compactMapValues { $0 as? String } ?? [:]
        controller = SceneCameraViewController(labels: labels)
        channel = FlutterMethodChannel(name: "video_enhancer_native/scene_camera_\(viewId)", binaryMessenger: messenger)
        super.init()
        // Child of the Flutter root so alerts and the system permission prompt can be presented from it.
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        if let root = scenes.flatMap({ $0.windows }).first(where: { $0.isKeyWindow })?.rootViewController {
            root.addChild(controller)
            controller.didMove(toParent: root)
        }
        controller.adviseHandler = { [weak self] text, capabilities, done in
            self?.channel.invokeMethod("advise", arguments: ["text": text, "capabilities": capabilities]) { reply in
                done(reply as? [String: Any])
            }
        }
        controller.shotHandler = { [weak self] kind, path in
            self?.channel.invokeMethod("enhance", arguments: ["kind": kind, "path": path])
        }
        channel.setMethodCallHandler { [weak self] call, result in
            switch call.method {
            case "setActive":
                let active = (call.arguments as? [String: Any])?["active"] as? Bool ?? true
                self?.controller.setActive(active)
                result(nil)
            case "dispose":
                self?.tearDown()
                result(nil)
            default:
                result(FlutterMethodNotImplemented)
            }
        }
    }

    deinit { tearDown() }

    func view() -> UIView { controller.view }

    private func tearDown() {
        guard !tornDown else { return }
        tornDown = true
        channel.setMethodCallHandler(nil)
        controller.dispose()
        controller.willMove(toParent: nil)
        controller.removeFromParent()
    }
}

