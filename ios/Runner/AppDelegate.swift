import Flutter
import UIKit
import UserNotifications
import flutter_local_notifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    FlutterLocalNotificationsPlugin.setPluginRegistrantCallback { (registry) in
      GeneratedPluginRegistrant.register(with: registry)
    }
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // Opens Khushu's notification settings once iOS no longer shows the
    // permission prompt (the Today "Reminders inactive" card).
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "KhushuSystemSettings") {
      FlutterMethodChannel(name: "khushu/system_settings", binaryMessenger: registrar.messenger())
        .setMethodCallHandler { call, result in
          guard call.method == "openNotificationSettings" else {
            result(FlutterMethodNotImplemented)
            return
          }
          let link: String
          if #available(iOS 16.0, *) {
            link = UIApplication.openNotificationSettingsURLString
          } else {
            link = UIApplication.openSettingsURLString
          }
          if let url = URL(string: link) {
            UIApplication.shared.open(url)
          }
          result(nil)
        }
    }
  }
}
