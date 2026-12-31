import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/account_store.dart';
import '../../state/focus_controller.dart';
import '../theme.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _rename(BuildContext context, AccountStore account) async {
    final controller = TextEditingController(text: account.user?.name);
    final name = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Your name'),
        content: TextField(controller: controller, autofocus: true, maxLength: 40, decoration: const InputDecoration(helperText: 'Shown on the leaderboard')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, controller.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    controller.dispose();
    if (name == null) return;
    try {
      await account.rename(name);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  Future<void> _delete(BuildContext context, AccountStore account, FocusController focus) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text('This permanently deletes your account, focus history, realm, chests and items. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(c).colorScheme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      focus.reset();
      await account.deleteAccount();
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AccountStore>();
    final focus = context.read<FocusController>();
    final user = account.user;
    final stats = account.stats;
    final theme = Theme.of(context);
    if (user == null) return const SizedBox.shrink();

    Widget stat(String label, String value) => Expanded(
          child: Column(children: [
            Text(value, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
            Text(label, style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
          ]),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: RefreshIndicator(
        onRefresh: account.refresh,
        child: ListView(padding: const EdgeInsets.symmetric(vertical: 16), children: [
          ListTile(
            leading: CircleAvatar(child: Text(user.displayName[0].toUpperCase())),
            title: Text(user.displayName, style: theme.textTheme.titleLarge),
            subtitle: user.email == null ? null : Text(user.email!),
            trailing: IconButton(icon: const Icon(Icons.edit), tooltip: 'Change name', onPressed: () => _rename(context, account)),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              stat('focused', formatMinutes(stats.totalMinutes)),
              stat('sessions', '${stats.sessionsCompleted}'),
              stat('day streak', '${stats.streakDays}'),
              stat('realm level', '${stats.realmLevel}'),
            ]),
          ),
          const SizedBox(height: 24),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Sign out'),
            onTap: () {
              focus.reset();
              account.signOut();
            },
          ),
          ListTile(
            leading: Icon(Icons.delete_forever, color: theme.colorScheme.error),
            title: Text('Delete account', style: TextStyle(color: theme.colorScheme.error)),
            onTap: () => _delete(context, account, focus),
          ),
        ]),
      ),
    );
  }
}
