import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../state/account_store.dart';
import '../theme.dart';
import '../widgets/balance.dart';
import '../widgets/royal.dart';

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
            icon: ShaderMask(
              shaderCallback: (r) => Royal.goldGradient.createShader(r),
              child: const Icon(Icons.redeem, size: 56, color: Colors.white),
            ),
            title: const Text('TREASURE!', textAlign: TextAlign.center),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CostLabel(coins: reward.coins, gems: reward.gems, size: 22),
                if (reward.itemName != null) ...[
                  const SizedBox(height: 16),
                  const OrnamentDivider(width: 140),
                  const SizedBox(height: 12),
                  Text(
                    reward.itemName!,
                    style: const TextStyle(fontFamily: Royal.display, fontSize: 20, fontWeight: FontWeight.w700, color: Royal.goldLight),
                  ),
                  Text(
                    '${reward.itemRarity} decoration'.toUpperCase(),
                    style: const TextStyle(letterSpacing: 2, fontSize: 12, color: Royal.muted),
                  ),
                ],
              ],
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(c),
                style: FilledButton.styleFrom(minimumSize: const Size(160, 46)),
                child: const Text('CLAIM'),
              ),
            ],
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
    final closed = chests?.where((c) => !c.isOpen).toList() ?? [];
    final opened = chests?.where((c) => c.isOpen).toList() ?? [];
    return Scaffold(
      appBar: AppBar(title: const Text('TREASURY'), actions: const [Balance()]),
      body: chests == null
          ? Center(
              child: _error == null
                  ? const CircularProgressIndicator()
                  : TextButton(
                      onPressed: _load,
                      child: Text('$_error\nTap to retry', textAlign: TextAlign.center),
                    ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  RoyalPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const SectionLabel('Next chest'),
                            const Spacer(),
                            Text(
                              '$_progress / $_every min',
                              style: const TextStyle(color: Royal.goldLight, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Stack(
                            children: [
                              Container(height: 12, color: Royal.night),
                              FractionallySizedBox(
                                widthFactor: (_progress / _every).clamp(0, 1).toDouble(),
                                child: Container(height: 12, decoration: const BoxDecoration(gradient: Royal.goldGradient)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Every hour of finished focus earns a chest of gold, gems and decorations.',
                          style: theme.textTheme.bodySmall?.copyWith(color: Royal.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (chests.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Finish focus sessions to earn your first chest.', textAlign: TextAlign.center),
                    ),
                  if (closed.isNotEmpty) ...[
                    SectionLabel('Ready to open (${closed.length})'),
                    const SizedBox(height: 12),
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.95,
                      children: [for (final c in closed) _ClosedChest(onOpen: _opening ? null : () => _open(c))],
                    ),
                    const SizedBox(height: 24),
                  ],
                  if (opened.isNotEmpty) ...[
                    const SectionLabel('Opened'),
                    const SizedBox(height: 8),
                    for (final c in opened)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: RoyalPanel(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Row(
                            children: [
                              const Icon(Icons.inventory_2_outlined, color: Royal.muted),
                              const SizedBox(width: 12),
                              Expanded(
                                child: CostLabel(coins: c.reward?.coins ?? 0, gems: c.reward?.gems ?? 0),
                              ),
                              if (c.reward?.itemName != null)
                                Text(
                                  c.reward!.itemName!,
                                  style: const TextStyle(color: Royal.goldLight, fontWeight: FontWeight.w600),
                                ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _ClosedChest extends StatelessWidget {
  const _ClosedChest({required this.onOpen});
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) => RoyalPanel(
    highlight: true,
    padding: const EdgeInsets.all(12),
    child: Column(
      children: [
        Expanded(
          child: Center(
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Royal.gold.withValues(alpha: 0.35), blurRadius: 30)],
              ),
              child: ShaderMask(
                shaderCallback: (r) => Royal.goldGradient.createShader(r),
                child: const Icon(Icons.redeem, size: 62, color: Colors.white),
              ),
            ),
          ),
        ),
        FilledButton(
          onPressed: onOpen,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(40)),
          child: const Text('OPEN'),
        ),
      ],
    ),
  );
}
