import DeviceActivity
import ManagedSettings

/// Lifts the focus-session block when the scheduled interval ends, even if
/// the main app is closed. Scheduled by ScreenTimeBlocker in AppDelegate.swift.
final class DeviceActivityMonitorExtension: DeviceActivityMonitor {
  private let store = ManagedSettingsStore(named: ManagedSettingsStore.Name("focusSession"))

  override func intervalDidEnd(for activity: DeviceActivityName) {
    super.intervalDidEnd(for: activity)
    if activity == DeviceActivityName("focusSession") {
      store.clearAllSettings()
    }
  }
}
