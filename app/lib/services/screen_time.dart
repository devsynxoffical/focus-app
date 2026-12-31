import 'dart:io' show Platform;

import 'package:flutter/services.dart';

/// Blocks distracting apps during focus sessions using Apple's Screen Time
/// API (iOS 16+). The native side lives in ios/Runner/AppDelegate.swift.
/// On other platforms every call is a no-op.
class ScreenTimeService {
  ScreenTimeService({MethodChannel? channel, bool? supported})
    : _channel = channel ?? const MethodChannel('focus_app/screen_time'),
      _supported = supported ?? Platform.isIOS;

  final MethodChannel _channel;
  final bool _supported;

  bool get isSupported => _supported;

  Future<bool> isAuthorized() => _call('isAuthorized');

  /// Shows Apple's permission prompt. Returns true if the user allowed it.
  Future<bool> requestAuthorization() => _call('requestAuthorization');

  /// Opens Apple's app picker. Returns true if at least one app or
  /// category is selected afterwards.
  Future<bool> pickApps() => _call('pickApps');

  Future<bool> hasSelection() => _call('hasSelection');

  /// Blocks the picked apps until [until] (the phone's clock). The native
  /// side also asks Apple's Device Activity monitor to lift the block at that
  /// time, so it ends even if this app is closed or offline.
  Future<void> blockApps({required DateTime until}) => _call('block', {'endsAt': until.millisecondsSinceEpoch});

  Future<void> unblockApps() => _call('unblock');

  Future<bool> _call(String method, [Map<String, Object?>? args]) async {
    if (!_supported) return false;
    try {
      return await _channel.invokeMethod<bool>(method, args) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
