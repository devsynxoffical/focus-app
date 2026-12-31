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
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ScreenTimeBlocker") else { return }
    let channel = FlutterMethodChannel(name: "focus_app/screen_time", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      ScreenTimeBlocker.shared.handle(call.method, result: result)
    }
    screenTimeChannel = channel
  }
}

/// Blocks the apps the user picked while a focus session runs, with Apple's
/// Screen Time API (Family Controls, individual authorization).
final class ScreenTimeBlocker {
  static let shared = ScreenTimeBlocker()

  private let store = ManagedSettingsStore(named: ManagedSettingsStore.Name("focusSession"))
  private let selectionKey = "screen_time_selection"

  func handle(_ method: String, result: @escaping FlutterResult) {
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
      block()
      result(true)
    case "unblock":
      store.clearAllSettings()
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

  private func block() {
    guard isAuthorized else { return }
    let s = loadSelection()
    store.shield.applications = s.applicationTokens.isEmpty ? nil : s.applicationTokens
    store.shield.applicationCategories = s.categoryTokens.isEmpty ? nil : .specific(s.categoryTokens)
    store.shield.webDomains = s.webDomainTokens.isEmpty ? nil : s.webDomainTokens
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
