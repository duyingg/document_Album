import Flutter
import UIKit
import Security
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
  private var imageReply: FlutterResult?

  override func application(_ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(name: "document_album/native",
      binaryMessenger: engineBridge.applicationRegistrar.messenger())
    channel.setMethodCallHandler { [weak self] call, reply in
      guard let self = self else { reply(FlutterError(code: "unavailable", message: nil, details: nil)); return }
      let args = call.arguments as? [String: Any] ?? [:]
      switch call.method {
      case "key":
        do { reply(try self.vaultKey().base64EncodedString()) }
        catch { reply(FlutterError(code: "key", message: error.localizedDescription, details: nil)) }
      case "image": self.pickImage(source: args["source"] as? String ?? "gallery", reply: reply)
      case "schedule": self.schedule(args: args, reply: reply)
      case "cancel":
        self.cancel(id: args["id"] as? String ?? "") { reply(nil) }
      case "clear":
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests(); reply(nil)
      case "excludeBackup":
        do {
          var url = URL(fileURLWithPath: args["path"] as? String ?? "")
          var values = URLResourceValues(); values.isExcludedFromBackup = true
          try url.setResourceValues(values); reply(nil)
        } catch { reply(FlutterError(code: "backup", message: error.localizedDescription, details: nil)) }
      default: reply(FlutterMethodNotImplemented)
      }
    }
  }

  private func vaultKey() throws -> Data {
    let tag = "com.documentalbum.vault.key.v1"
    let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
      kSecAttrAccount as String: tag, kSecReturnData as String: true,
      kSecMatchLimit as String: kSecMatchLimitOne]
    var item: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &item)
    if status == errSecSuccess, let key = item as? Data { return key }
    if status != errSecItemNotFound { throw NSError(domain: "Keychain", code: Int(status)) }
    var bytes = [UInt8](repeating: 0, count: 32)
    guard SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes) == errSecSuccess else {
      throw NSError(domain: "Random", code: -1)
    }
    let key = Data(bytes)
    let add: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
      kSecAttrAccount as String: tag, kSecValueData as String: key,
      kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly]
    let added = SecItemAdd(add as CFDictionary, nil)
    guard added == errSecSuccess else { throw NSError(domain: "Keychain", code: Int(added)) }
    return key
  }

  private func activeController() -> UIViewController? {
    let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
    var controller = scene?.windows.first(where: { $0.isKeyWindow })?.rootViewController
    while let presented = controller?.presentedViewController { controller = presented }
    return controller
  }
  private func pickImage(source: String, reply: @escaping FlutterResult) {
    guard imageReply == nil else { reply(FlutterError(code: "busy", message: nil, details: nil)); return }
    let picker = UIImagePickerController()
    let kind: UIImagePickerController.SourceType = source == "camera" ? .camera : .photoLibrary
    guard UIImagePickerController.isSourceTypeAvailable(kind), let host = activeController() else {
      reply(FlutterError(code: "unavailable", message: "图片来源不可用", details: nil)); return
    }
    picker.sourceType = kind
    picker.delegate = self
    imageReply = reply
    host.present(picker, animated: true)
  }
  func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
    picker.dismiss(animated: true)
    imageReply?(nil); imageReply = nil
  }
  func imagePickerController(_ picker: UIImagePickerController,
    didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
    picker.dismiss(animated: true)
    guard let image = info[.originalImage] as? UIImage else { imageReply?(nil); imageReply = nil; return }
    let maxSide = max(image.size.width, image.size.height)
    let scale = min(1, 1600 / maxSide)
    let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
    let rendered = UIGraphicsImageRenderer(size: size).image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
    imageReply?(rendered.jpegData(compressionQuality: 0.82)?.base64EncodedString())
    imageReply = nil
  }

  private func cancel(id: String, done: @escaping () -> Void) {
    let center = UNUserNotificationCenter.current()
    center.getPendingNotificationRequests { requests in
      let ids = requests.map(\.identifier).filter { $0.hasPrefix("expiry-\(id)-") }
      center.removePendingNotificationRequests(withIdentifiers: ids)
      DispatchQueue.main.async { done() }
    }
  }
  private func schedule(args: [String: Any], reply: @escaping FlutterResult) {
    guard let id = args["id"] as? String, let expiry = args["expiry"] as? String,
      let days = args["days"] as? [Int],
      let date = DateFormatter.yyyyMMdd.date(from: expiry) else { reply("unavailable"); return }
    let center = UNUserNotificationCenter.current()
    let calendar = Calendar(identifier: .gregorian)
    let requests = Set(days).compactMap { day -> UNNotificationRequest? in
      guard day >= 0, let reminder = calendar.date(byAdding: .day, value: -day, to: date) else { return nil }
      var parts = calendar.dateComponents([.year, .month, .day], from: reminder)
      parts.calendar = calendar
      parts.hour = 9
      parts.minute = 0
      let content = UNMutableNotificationContent()
      content.title = "证件到期提醒"
      content.body = "请打开证件集邮册查看即将到期的证件"
      return UNNotificationRequest(identifier: "expiry-\(id)-\(day)", content: content,
        trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
    }
    func upcomingRequests() -> [UNNotificationRequest] {
      let now = Date()
      return requests.filter {
        guard let next = ($0.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate() else { return false }
        return next > now
      }
    }
    cancel(id: id) {
      guard !upcomingRequests().isEmpty else { reply("datesPassed"); return }
      center.requestAuthorization(options: [.alert, .badge, .sound]) { allowed, error in
        DispatchQueue.main.async {
          if error != nil { reply("unavailable"); return }
          guard allowed else { reply("permissionDenied"); return }
          let upcoming = upcomingRequests()
          guard !upcoming.isEmpty else { reply("datesPassed"); return }
          let group = DispatchGroup()
          var failed = false
          for request in upcoming {
            group.enter()
            center.add(request) { error in
              DispatchQueue.main.async {
                if error != nil { failed = true }
                group.leave()
              }
            }
          }
          group.notify(queue: .main) {
            if failed {
              center.removePendingNotificationRequests(withIdentifiers: upcoming.map(\.identifier))
              reply("unavailable")
            } else {
              reply("scheduled")
            }
          }
        }
      }
    }
  }
}

private extension DateFormatter {
  static let yyyyMMdd: DateFormatter = {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.calendar = Calendar(identifier: .gregorian)
    formatter.timeZone = .autoupdatingCurrent
    formatter.dateFormat = "yyyy-MM-dd"
    return formatter
  }()
}
