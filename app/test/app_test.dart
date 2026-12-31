import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/ui/widgets/royal.dart';
import 'package:focus_app/api/api_client.dart';
import 'package:focus_app/app.dart';
import 'package:focus_app/models/models.dart';
import 'package:focus_app/services/screen_time.dart';
import 'package:focus_app/state/account_store.dart';
import 'package:focus_app/state/focus_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_backend.dart';

class _FakeScreenTime extends ScreenTimeService {
  _FakeScreenTime() : super(supported: false);
  int blocks = 0;
  int unblocks = 0;
  @override
  Future<void> blockApps({required DateTime until}) async => blocks++;
  @override
  Future<void> unblockApps() async => unblocks++;
}

Future<(FakeBackend, AccountStore, FocusController, _FakeScreenTime)> _setup({Map<String, Object> prefs = const {}}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final backend = FakeBackend();
  final api = ApiClient(baseUrl: 'https://api.test', httpClient: backend.client);
  final account = AccountStore(api, await SharedPreferences.getInstance());
  final st = _FakeScreenTime();
  final focus = FocusController(api: api, account: account, screenTime: st, clock: () => backend.now);
  return (backend, account, focus, st);
}

void main() {
  Motion.enabled = false;
  group('models', () {
    test('session remaining time and progress', () {
      final s = FocusSession.fromJson({'id': 'x', 'plannedMinutes': 10, 'startedAt': '2026-06-01T10:00:00Z', 'status': 'active'});
      final at = DateTime.utc(2026, 6, 1, 10, 4);
      expect(s.remaining(at), const Duration(minutes: 6));
      expect(s.progress(at), closeTo(0.4, 0.001));
      expect(s.remaining(DateTime.utc(2026, 6, 1, 11)), Duration.zero);
    });

    test('realm upgrade cost scales with level and stops at max', () {
      final realm = Realm.fromJson({
        'gridSize': 6,
        'maxLevel': 5,
        'realmLevel': 2,
        'placements': [
          {'id': 'p', 'kind': 'building', 'key': 'cottage', 'level': 2, 'x': 0, 'y': 0},
          {'id': 'q', 'kind': 'building', 'key': 'cottage', 'level': 5, 'x': 1, 'y': 0},
        ],
        'buildings': [
          {
            'key': 'cottage',
            'name': 'Cottage',
            'unlockLevel': 0,
            'unlocked': true,
            'cost': {'coins': 60, 'gems': 0},
          },
        ],
        'inventory': [],
      });
      expect(realm.upgradeCost(realm.at(0, 0)!)!.coins, 180);
      expect(realm.upgradeCost(realm.at(1, 0)!), isNull);
      expect(realm.at(3, 3), isNull);
    });
  });

  group('account', () {
    test('login stores the token; restore signs back in; wrong password fails', () async {
      final (_, account, _, _) = await _setup();
      await expectLater(account.login('a@ex.com', 'nope'), throwsA(isA<ApiException>()));
      expect(account.status, isNot(AccountStatus.signedIn));
      await account.login('a@ex.com', 'password123');
      expect(account.status, AccountStatus.signedIn);
      expect(account.prefs.getString('auth_token'), 'tok');

      final (_, again, _, _) = await _setup(prefs: {'auth_token': 'tok'});
      await again.restore();
      expect(again.status, AccountStatus.signedIn);
      expect(again.user!.name, 'Ann');
    });

    test('a rejected token signs out', () async {
      final (backend, account, _, _) = await _setup(prefs: {'auth_token': 'tok'});
      backend.rejectToken = true;
      await account.restore();
      expect(account.status, AccountStatus.signedOut);
      expect(account.prefs.getString('auth_token'), isNull);
    });

    test('delete account calls the server and signs out', () async {
      final (backend, account, _, _) = await _setup();
      await account.login('a@ex.com', 'password123');
      await account.deleteAccount();
      expect(backend.requests, contains('DELETE /me'));
      expect(account.status, AccountStatus.signedOut);
    });
  });

  group('focus', () {
    test('full session: start, block apps, finish pays coins and unblocks', () async {
      final (backend, account, focus, st) = await _setup();
      await account.login('a@ex.com', 'password123');
      focus.setBlocking(true);
      await focus.start(25);
      expect(focus.running, isTrue);
      expect(st.blocks, 1);
      backend.now = backend.now.add(const Duration(minutes: 10));
      expect(focus.remaining, const Duration(minutes: 15));
      backend.now = backend.now.add(const Duration(minutes: 15));
      final result = await focus.finish();
      expect(result!.session.completed, isTrue);
      expect(account.user!.coins, 60);
      expect(focus.running, isFalse);
      expect(st.unblocks, 1);
      focus.dispose();
    });

    test('load finishes a session whose time ran out while away', () async {
      final (backend, account, focus, _) = await _setup();
      await account.login('a@ex.com', 'password123');
      await focus.start(15);
      backend.now = backend.now.add(const Duration(hours: 2));
      await focus.load();
      expect(focus.running, isFalse);
      expect(focus.lastResult!.session.completed, isTrue);
      focus.dispose();
    });

    test('blocked apps are released when time is up even if the server cannot be reached', () async {
      final (backend, account, focus, st) = await _setup();
      await account.login('a@ex.com', 'password123');
      focus.setBlocking(true);
      await focus.start(15);
      expect(st.blocks, 1);
      backend.now = backend.now.add(const Duration(hours: 1));
      backend.failFinish = true;
      await expectLater(focus.load(), throwsA(isA<ApiException>()));
      expect(st.unblocks, 1);
      focus.dispose();
    });
  });

  testWidgets('signed-out users see the welcome screen and can sign in by email', (tester) async {
    final (_, account, focus, _) = await _setup();
    await tester.runAsync(account.restore);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: account),
          ChangeNotifierProvider.value(value: focus),
        ],
        child: const FocusApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Continue with email'), findsOneWidget);
    expect(find.text('Continue with Apple'), findsNothing); // not iOS in tests

    await tester.tap(find.text('Continue with email'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'a@ex.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'password123');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(account.status, AccountStatus.signedIn);
    expect(find.text('Welcome back, Ann'), findsOneWidget);
    focus.reset();
  });
}
