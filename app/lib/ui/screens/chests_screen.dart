import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../state/account_store.dart';
import '../theme.dart';
import '../widgets/balance.dart';

class ChestsScreen extends StatefulWidget {
  const ChestsScreen({super.key});

  @override
  State<ChestsScreen> createState() => _ChestsScreenState();
}

class _ChestsScreenState extends State<ChestsScreen> {
  List<Chest>? _chests;
  int _progress = 0;
  int _every = 60;
  Object? _error;
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await context.read<AccountStore>().api.get('/chests');
      if (!mounted) return;
      setState(() {
        _chests = [for (final c in res['chests'] as List) Chest.fromJson(c as Map<String, dynamic>)];
        _progress = res['progressMinutes'] as int;
        _every = res['chestEveryMinutes'] as int;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _open(Chest chest) async {
    setState(() => _opening = true);
    final account = context.read<AccountStore>();
    try {
      final res = await account.api.post('/chests/${chest.id}/open');
      account.updateUser(res['user'] as Map<String, dynamic>);
      final reward = ChestReward.fromJson(res['reward'] as Map<String, dynamic>);
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            icon: const Icon(Icons.redeem, size: 48, color: gold),
            title: const Text('Chest opened!'),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              CostLabel(coins: reward.coins, gems: reward.gems),
              if (reward.itemName != null) ...[
                const SizedBox(height: 12),
                Text('New decoration: ${reward.itemName} (${reward.itemRarity})'),
              ],
            ]),
            actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Nice'))],
          ),
        );
      }
      await _load();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final chests = _chests;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Chests'), actions: const [Balance()]),
      body: chests == null
          ? Center(
              child: _error == null
                  ? const CircularProgressIndicator()
                  : TextButton(onPressed: _load, child: Text('$_error\nTap to retry', textAlign: TextAlign.center)),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(padding: const EdgeInsets.all(16), children: [
                Text('Next chest', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                LinearProgressIndicator(value: _progress / _every, minHeight: 10, borderRadius: BorderRadius.circular(5)),
                const SizedBox(height: 4),
                Text('$_progress of $_every focused minutes', style: theme.textTheme.bodySmall),
                const SizedBox(height: 24),
                if (chests.isEmpty) const Text('Finish focus sessions to earn your first chest.'),
                for (final c in chests)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: Icon(c.isOpen ? Icons.inventory_2_outlined : Icons.redeem, color: c.isOpen ? null : gold),
                      title: Text(c.isOpen ? 'Opened chest' : 'New chest'),
                      subtitle: c.reward == null
                          ? null
                          : Text('${c.reward!.coins} coins, ${c.reward!.gems} gems${c.reward!.itemName != null ? ', ${c.reward!.itemName}' : ''}'),
                      trailing: c.isOpen ? null : FilledButton(onPressed: _opening ? null : () => _open(c), style: FilledButton.styleFrom(minimumSize: const Size(80, 40)), child: const Text('Open')),
                    ),
                  ),
              ]),
            ),
    );
  }
}
