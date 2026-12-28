import Flutter
import SafariServices
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "WebSheet") {
      WebSheet.register(with: registrar)
    }
  }
}

/// Shows web pages with Safari in a sheet over the app, that is closed by swiping down.
/// The Safari page of url_launcher covers the whole screen.
enum WebSheet {
  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "miru_anime/device", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { [weak registrar] call, result in
      guard call.method == "openWebPage" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let arguments = call.arguments as? [String: Any],
        let url = (arguments["url"] as? String).flatMap(URL.init(string:)),
        var presenter = registrar?.viewController
      else {
        result(FlutterError(code: "UNAVAILABLE", message: "The page can't be shown", details: nil))
        return
      }
      while let presented = presenter.presentedViewController {
        presenter = presented
      }
      let safari = SFSafariViewController(url: url)
      safari.modalPresentationStyle = .pageSheet
      presenter.present(safari, animated: true)
      result(nil)
    }
  }
}
