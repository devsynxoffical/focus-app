import DeviceActivity
import FamilyControls
import Flutter
import ManagedSettings
import SwiftUI
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var screenTimeChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    ScreenTimeBlocker.shared.startWatchingForExpiry()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ScreenTimeBlocker") else { return }
    let channel = FlutterMethodChannel(name: "focus_app/screen_time", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      ScreenTimeBlocker.shared.handle(call.method, arguments: call.arguments, result: result)
    }
    screenTimeChannel = channel
  }
}

extension DeviceActivityName {
  /// Shared with the FocusMonitor extension, which lifts the block when it ends.
  static let focusSession = Self("focusSession")
}

/// Blocks the apps the user picked while a focus session runs, with Apple's
/// Screen Time API (Family Controls, individual authorization).
///
/// The block is lifted three ways, so it never outlasts the timer:
/// the Flutter side calls "unblock"; Apple's Device Activity monitor (the
/// FocusMonitor extension) clears it when the scheduled interval ends, even
/// if this app is closed; and on every launch or return to the foreground
/// this app clears a block whose end time has passed.
final class ScreenTimeBlocker {
  static let shared = ScreenTimeBlocker()

  // The same named store is used by the FocusMonitor extension.
  private let store = ManagedSettingsStore(named: ManagedSettingsStore.Name("focusSession"))
  private let selectionKey = "screen_time_selection"
  private let endsAtKey = "screen_time_block_ends_at"
  private var observer: NSObjectProtocol?

  func startWatchingForExpiry() {
    releaseIfExpired()
    observer = NotificationCenter.default.addObserver(
      forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main
    ) { [weak self] _ in self?.releaseIfExpired() }
  }

  private func releaseIfExpired() {
    let endsAt = UserDefaults.standard.double(forKey: endsAtKey)
    if endsAt > 0 && Date().timeIntervalSince1970 >= endsAt { unblock() }
  }

  func handle(_ method: String, arguments: Any?, result: @escaping FlutterResult) {
    switch method {
    case "isAuthorized":
      result(isAuthorized)
    case "requestAuthorization":
      Task { @MainActor in
        do {
          try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
        } catch {
          // Declined or unavailable: reported as false below.
        }
        result(self.isAuthorized)
      }
    case "pickApps":
      Task { @MainActor in self.presentPicker { result($0) } }
    case "hasSelection":
      result(hasSelection(loadSelection()))
    case "block":
      let ms = (arguments as? [String: Any])?["endsAt"] as? NSNumber
      guard let ms else {
        result(FlutterError(code: "bad_args", message: "endsAt is required", details: nil))
        return
      }
      block(until: Date(timeIntervalSince1970: ms.doubleValue / 1000))
      result(true)
    case "unblock":
      unblock()
      result(true)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private var isAuthorized: Bool {
    AuthorizationCenter.shared.authorizationStatus == .approved
  }

  private func hasSelection(_ s: FamilyActivitySelection) -> Bool {
    !s.applicationTokens.isEmpty || !s.categoryTokens.isEmpty || !s.webDomainTokens.isEmpty
  }

  private func block(until end: Date) {
    guard isAuthorized, end > Date() else { return }
    let s = loadSelection()
    store.shield.applications = s.applicationTokens.isEmpty ? nil : s.applicationTokens
    store.shield.applicationCategories = s.categoryTokens.isEmpty ? nil : .specific(s.categoryTokens)
    store.shield.webDomains = s.webDomainTokens.isEmpty ? nil : s.webDomainTokens
    UserDefaults.standard.set(end.timeIntervalSince1970, forKey: endsAtKey)
    scheduleRelease(at: end)
  }

  private func unblock() {
    store.clearAllSettings()
    DeviceActivityCenter().stopMonitoring([.focusSession])
    UserDefaults.standard.removeObject(forKey: endsAtKey)
  }

  /// Asks Apple to call the FocusMonitor extension when the session ends.
  /// Apple needs an interval of at least 15 minutes, so a shorter remaining
  /// time is padded at the start (in the past), never at the end.
  private func scheduleRelease(at end: Date) {
    let start = min(Date(), end.addingTimeInterval(-15 * 60))
    let parts: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]
    let calendar = Calendar.current
    let schedule = DeviceActivitySchedule(
      intervalStart: calendar.dateComponents(parts, from: start),
      intervalEnd: calendar.dateComponents(parts, from: end),
      repeats: false
    )
    let center = DeviceActivityCenter()
    center.stopMonitoring([.focusSession])
    do {
      try center.startMonitoring(.focusSession, during: schedule)
    } catch {
      // Without the monitor the app still lifts the block on its next launch.
      NSLog("FocusMonitor schedule failed: \(error)")
    }
  }

  private func loadSelection() -> FamilyActivitySelection {
    guard let data = UserDefaults.standard.data(forKey: selectionKey),
          let s = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data)
    else { return FamilyActivitySelection() }
    return s
  }

  private func save(_ s: FamilyActivitySelection) {
    if let data = try? JSONEncoder().encode(s) {
      UserDefaults.standard.set(data, forKey: selectionKey)
    }
  }

  @MainActor
  private func presentPicker(completion: @escaping (Bool) -> Void) {
    guard let top = Self.topViewController() else {
      completion(false)
      return
    }
    var host: UIViewController?
    let view = AppPickerView(initial: loadSelection()) { [weak self] picked in
      if let self, let picked { self.save(picked) }
      host?.dismiss(animated: true)
      completion(self?.hasSelection(self?.loadSelection() ?? FamilyActivitySelection()) ?? false)
    }
    let controller = UIHostingController(rootView: view)
    host = controller
    top.present(controller, animated: true)
  }

  @MainActor
  private static func topViewController() -> UIViewController? {
    let window = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .first { $0.isKeyWindow }
    var top = window?.rootViewController
    while let presented = top?.presentedViewController { top = presented }
    return top
  }
}

/// Apple's app picker with Cancel / Done buttons.
private struct AppPickerView: View {
  @State private var selection: FamilyActivitySelection
  let onFinish: (FamilyActivitySelection?) -> Void

  init(initial: FamilyActivitySelection, onFinish: @escaping (FamilyActivitySelection?) -> Void) {
    _selection = State(initialValue: initial)
    self.onFinish = onFinish
  }

  var body: some View {
    NavigationView {
      FamilyActivityPicker(selection: $selection)
        .navigationTitle("Apps to block")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .cancellationAction) { Button("Cancel") { onFinish(nil) } }
          ToolbarItem(placement: .confirmationAction) { Button("Done") { onFinish(selection) } }
        }
    }
  }
}
