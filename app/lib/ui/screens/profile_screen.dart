import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config.dart';

import '../../state/account_store.dart';
import '../../state/focus_controller.dart';
import '../theme.dart';
import '../widgets/royal.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _rename(BuildContext context, AccountStore account) async {
    final controller = TextEditingController(text: account.user?.name);
    final name = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Your name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 40,
          decoration: const InputDecoration(helperText: 'Shown on the leaderboard'),
        ),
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

    Widget stat(String art, String label, String value) => Expanded(
      child: Column(
        children: [
          Art(art, size: 40),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: Royal.parchment),
            ),
          ),
          Text(
            label.toUpperCase(),
            style: const TextStyle(fontSize: 10, letterSpacing: 1.2, color: Royal.muted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: RefreshIndicator(
        onRefresh: account.refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Center(child: Crest(size: 96, letter: user.displayName[0].toUpperCase())),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    user.displayName,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: Royal.goldLight,
                      fontWeight: FontWeight.w800,
                      shadows: Royal.textShadow,
                    ),
                  ),
                ),
                IconButton(icon: const Icon(Icons.edit, size: 18), tooltip: 'Change name', onPressed: () => _rename(context, account)),
              ],
            ),
            if (user.email != null)
              Text(
                user.email!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Royal.parchment, shadows: Royal.textShadow),
              ),
            const SizedBox(height: 8),
            const Center(child: OrnamentDivider()),
            const SizedBox(height: 20),
            RoyalPanel(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
              child: Row(
                children: [
                  stat('coin', 'focused', formatMinutes(stats.totalMinutes)),
                  stat('banner', 'sessions', '${stats.sessionsCompleted}'),
                  stat('tree', 'day streak', '${stats.streakDays}'),
                  stat('keep', 'realm level', '${stats.realmLevel}'),
                ],
              ),
            ),
            const SizedBox(height: 20),
            RoyalPanel(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  const Art('island', size: 84),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Realm level ${stats.realmLevel}',
                          style: theme.textTheme.titleLarge?.copyWith(color: Royal.goldLight, fontWeight: FontWeight.w800),
                        ),
                        const Text(
                          'Keep focusing to grow your kingdom and unlock new buildings.',
                          style: TextStyle(color: Royal.muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            RoyalPanel(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.description_outlined),
                    title: const Text('Terms of Use'),
                    trailing: const Icon(Icons.open_in_new, size: 18),
                    onTap: () => launchUrl(Uri.parse(AppConfig.termsUrl), mode: LaunchMode.inAppBrowserView),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: const Text('Privacy Policy'),
                    trailing: const Icon(Icons.open_in_new, size: 18),
                    onTap: () => launchUrl(Uri.parse(AppConfig.privacyUrl), mode: LaunchMode.inAppBrowserView),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    leading: const Icon(Icons.logout),
                    title: const Text('Sign out'),
                    onTap: () {
                      focus.reset();
                      account.signOut();
                    },
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    leading: Icon(Icons.delete_forever, color: theme.colorScheme.error),
                    title: Text('Delete account', style: TextStyle(color: theme.colorScheme.error)),
                    onTap: () => _delete(context, account, focus),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
