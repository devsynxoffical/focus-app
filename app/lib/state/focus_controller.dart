import 'dart:async';

import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/models.dart';
import '../services/screen_time.dart';
import 'account_store.dart';

class FocusResult {
  const FocusResult({required this.session, required this.chestsEarned});
  final FocusSession session;
  final int chestsEarned;
}

/// Runs the focus timer. The server owns the session times; the app only
/// counts down against them, corrected for the phone's clock offset.
class FocusController extends ChangeNotifier {
  FocusController({required this.api, required this.account, required this.screenTime, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final ApiClient api;
  final AccountStore account;
  final ScreenTimeService screenTime;
  final DateTime Function() _clock;

  FocusSession? session;
  bool busy = false;
  bool blockingEnabled = false;
  FocusResult? lastResult;
  Duration _serverOffset = Duration.zero;
  Timer? _ticker;

  DateTime get now => _clock().add(_serverOffset);
  bool get running => session != null;
  Duration get remaining => session?.remaining(now) ?? Duration.zero;
  double get progress => session?.progress(now) ?? 0;

  void _syncClock(Map<String, dynamic> res) {
    final server = res['serverTime'] as String?;
    if (server != null) _serverOffset = DateTime.parse(server).difference(_clock());
  }

  /// Loads a session that is still running (for example after a restart)
  /// and finishes it if its time is already up.
  Future<void> load() async {
    final res = await api.get('/focus/active');
    _syncClock(res);
    final s = res['session'];
    session = s == null ? null : FocusSession.fromJson(s as Map<String, dynamic>);
    // No running session, or its time is up: make sure nothing stays blocked,
    // even if finishing it on the server fails below.
    if (session == null || remaining == Duration.zero) unawaited(screenTime.unblockApps());
    if (session != null) {
      if (remaining == Duration.zero) {
        await finish();
        return;
      }
      _startTicker();
    }
    notifyListeners();
  }

  Future<void> start(int minutes) async {
    busy = true;
    notifyListeners();
    try {
      final res = await api.post('/focus/start', {'plannedMinutes': minutes});
      _syncClock(res);
      session = FocusSession.fromJson(res['session'] as Map<String, dynamic>);
      lastResult = null;
      if (blockingEnabled) await screenTime.blockApps(until: _clock().add(remaining));
      _startTicker();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Ends the session. Before the planned time this counts as giving up.
  Future<FocusResult?> finish() async {
    final current = session;
    if (current == null || busy) return null;
    busy = true;
    notifyListeners();
    try {
      final res = await api.post('/focus/${current.id}/finish');
      final result = FocusResult(
        session: FocusSession.fromJson(res['session'] as Map<String, dynamic>),
        chestsEarned: res['chestsEarned'] as int,
      );
      account.updateUser(res['user'] as Map<String, dynamic>);
      lastResult = result;
      _stop();
      unawaited(account.refresh().catchError((_) {}));
      return result;
    } on ApiException catch (e) {
      // The server no longer has it running: clear it locally too.
      if (e.status == 404) _stop();
      rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  void setBlocking(bool enabled) {
    blockingEnabled = enabled;
    notifyListeners();
  }

  void clearResult() {
    lastResult = null;
    notifyListeners();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (remaining == Duration.zero) {
        _ticker?.cancel();
        // Lift the block on the phone right away; the server call may fail
        // when offline and is retried on the next load.
        unawaited(screenTime.unblockApps());
        unawaited(finish().catchError((_) => null));
      }
      notifyListeners();
    });
  }

  void _stop() {
    _ticker?.cancel();
    session = null;
    unawaited(screenTime.unblockApps());
  }

  /// Signing out or deleting the account stops the timer and blocking.
  void reset() {
    _ticker?.cancel();
    session = null;
    lastResult = null;
    unawaited(screenTime.unblockApps());
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
