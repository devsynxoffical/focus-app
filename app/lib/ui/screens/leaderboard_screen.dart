import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../state/account_store.dart';
import '../theme.dart';
import '../widgets/royal.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  String _period = 'week';
  List<LeaderboardEntry>? _entries;
  int? _myRank;
  int _myMinutes = 0;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await context.read<AccountStore>().api.get('/leaderboard?period=$_period');
      if (!mounted) return;
      final me = res['me'] as Map<String, dynamic>;
      setState(() {
        _entries = [for (final e in res['entries'] as List) LeaderboardEntry.fromJson(e as Map<String, dynamic>)];
        _myRank = me['rank'] as int?;
        _myMinutes = me['minutes'] as int;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entries = _entries;
    return Scaffold(
      appBar: AppBar(title: const Text('Hall of Fame')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: RoyalPanel(
              padding: const EdgeInsets.fromLTRB(12, 10, 16, 10),
              child: Row(
                children: [
                  const Art('keep', size: 64),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Greatest kingdoms',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Royal.goldLight, fontWeight: FontWeight.w800),
                        ),
                        const Text('Ranked by minutes of finished focus', style: TextStyle(color: Royal.muted, fontSize: 12)),
                      ],
                    ),
                  ),
                  const Art('banner', size: 44),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 'week', label: Text('This week')),
                  ButtonSegment(value: 'all', label: Text('All time')),
                ],
                selected: {_period},
                onSelectionChanged: (s) {
                  setState(() => (_period = s.first, _entries = null));
                  _load();
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: RoyalPanel(
              highlight: true,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  const Icon(Icons.person, color: Royal.goldLight),
                  const SizedBox(width: 12),
                  const Text('Your standing', style: TextStyle(fontWeight: FontWeight.w600)),
                  const Spacer(),
                  Text(formatMinutes(_myMinutes), style: const TextStyle(color: Royal.muted)),
                  const SizedBox(width: 14),
                  Text(
                    _myRank == null ? '—' : '#$_myRank',
                    style: const TextStyle(fontFamily: Royal.display, fontWeight: FontWeight.w700, fontSize: 20, color: Royal.goldLight),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: entries == null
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
                    child: entries.isEmpty
                        ? ListView(
                            children: const [
                              Padding(
                                padding: EdgeInsets.all(24),
                                child: Text('No finished sessions yet. Be the first!', textAlign: TextAlign.center),
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            itemCount: entries.length,
                            itemBuilder: (_, i) => _RankRow(entry: entries[i]),
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({required this.entry});
  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    final medal = switch (entry.rank) {
      1 => Royal.gold,
      2 => Royal.silver,
      3 => Royal.bronze,
      _ => null,
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: entry.isMe ? Royal.gold.withValues(alpha: 0.12) : Royal.navyLight.withValues(alpha: 0.55),
        border: Border.all(color: entry.isMe ? Royal.gold : (medal ?? Royal.gold).withValues(alpha: medal != null ? 0.6 : 0.15)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            height: 40,
            child: medal != null
                ? Stack(
                    alignment: Alignment.center,
                    children: [Icon(Icons.workspace_premium, color: medal, size: 38)],
                  )
                : Center(
                    child: Text(
                      '${entry.rank}',
                      style: const TextStyle(fontFamily: Royal.display, fontWeight: FontWeight.w700, fontSize: 16, color: Royal.muted),
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              entry.isMe ? '${entry.name} (you)' : entry.name,
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16, color: entry.isMe ? Royal.goldLight : Royal.parchment),
            ),
          ),
          Text(
            formatMinutes(entry.minutes),
            style: TextStyle(fontWeight: FontWeight.w600, color: medal ?? Royal.muted),
          ),
        ],
      ),
    );
  }
}
