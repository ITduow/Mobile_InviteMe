import AudioToolbox
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let qrChannelName = "com.inviteme.app/qr_scanner"
  private let mediaSaverChannelName = "com.inviteme.app/media_saver"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let messenger = engineBridge.applicationRegistrar.messenger()

    let qrChannel = FlutterMethodChannel(
      name: qrChannelName,
      binaryMessenger: messenger
    )
    qrChannel.setMethodCallHandler { call, result in
      switch call.method {
      case "isSupported":
        result(false)
      case "playFeedback":
        let args = call.arguments as? [String: Any]
        let tone = args?["tone"] as? String ?? "success"
        switch tone {
        case "warning":
          AudioServicesPlaySystemSound(1053)
        case "error":
          AudioServicesPlaySystemSound(1073)
        default:
          AudioServicesPlaySystemSound(1057)
        }
        result(nil)
      case "scanQr":
        result(FlutterMethodNotImplemented)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    let mediaChannel = FlutterMethodChannel(
      name: mediaSaverChannelName,
      binaryMessenger: messenger
    )
    mediaChannel.setMethodCallHandler { call, result in
      guard call.method == "savePngToGallery" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard
        let args = call.arguments as? [String: Any],
        let typedData = args["bytes"] as? FlutterStandardTypedData,
        let image = UIImage(data: typedData.data)
      else {
        result(
          FlutterError(
            code: "INVALID_BYTES",
            message: "Không có dữ liệu ảnh QR hợp lệ để lưu.",
            details: nil
          )
        )
        return
      }
      UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
      result("Photos/InviteMe")
    }
  }
}
