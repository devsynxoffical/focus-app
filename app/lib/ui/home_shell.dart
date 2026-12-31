import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/focus_controller.dart';
import 'theme.dart';
import 'screens/chests_screen.dart';
import 'screens/focus_screen.dart';
import 'screens/leaderboard_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/realm_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  static const _scenes = [RoyalBackdrop.focus, RoyalBackdrop.realm, RoyalBackdrop.treasury, RoyalBackdrop.ranks, RoyalBackdrop.realm];

  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _resume();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Coming back to the app picks up a session that ended meanwhile.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _resume();
  }

  void _resume() => context.read<FocusController>().load().catchError((_) {});

  @override
  Widget build(BuildContext context) {
    // Rebuilt per switch, so each tab reloads fresh data when opened.
    final pages = [const FocusScreen(), const RealmScreen(), const ChestsScreen(), const LeaderboardScreen(), const ProfileScreen()];
    return Scaffold(
      body: RoyalBackdrop(image: _scenes[_tab], dim: 0.42, child: pages[_tab]),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: Royal.gold.withValues(alpha: 0.35))),
        ),
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.timer_outlined), selectedIcon: Icon(Icons.timer), label: 'Focus'),
            NavigationDestination(icon: Icon(Icons.castle_outlined), selectedIcon: Icon(Icons.castle), label: 'Realm'),
            NavigationDestination(icon: Icon(Icons.redeem_outlined), selectedIcon: Icon(Icons.redeem), label: 'Treasury'),
            NavigationDestination(
              icon: Icon(Icons.workspace_premium_outlined),
              selectedIcon: Icon(Icons.workspace_premium),
              label: 'Ranks',
            ),
            NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
          ],
        ),
      ),
    );
  }
}
