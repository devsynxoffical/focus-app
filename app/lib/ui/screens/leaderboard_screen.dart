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
                        const Text('Ranked by focus time', style: TextStyle(color: Royal.muted, fontSize: 12)),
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
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            children: [
                              if (entries.length >= 3) ...[_Podium(top: entries.take(3).toList()), const SizedBox(height: 12)],
                              for (final e in entries.length >= 3 ? entries.skip(3) : entries) _RankRow(entry: e),
                            ],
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

class _Podium extends StatelessWidget {
  const _Podium({required this.top});
  final List<LeaderboardEntry> top;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Expanded(
        child: _Step(entry: top[1], height: 92, color: Royal.silver, art: 'library'),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: _Step(entry: top[0], height: 124, color: Royal.gold, art: 'keep', crown: true),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: _Step(entry: top[2], height: 72, color: Royal.bronze, art: 'watchtower'),
      ),
    ],
  );
}

class _Step extends StatelessWidget {
  const _Step({required this.entry, required this.height, required this.color, required this.art, this.crown = false});
  final LeaderboardEntry entry;
  final double height;
  final Color color;
  final String art;
  final bool crown;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (crown) const Icon(Icons.emoji_events, color: Royal.goldLight, size: 26),
      crown ? Animated.float(amount: 4, child: Art(art, size: 84)) : Art(art, size: 68),
      const SizedBox(height: 4),
      Text(
        entry.isMe ? '${entry.name} (you)' : entry.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontWeight: FontWeight.w700, color: entry.isMe ? Royal.goldLight : Royal.parchment, shadows: Royal.textShadow),
      ),
      Text(
        formatMinutes(entry.minutes),
        style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w700, shadows: Royal.textShadow),
      ),
      const SizedBox(height: 6),
      Container(
        height: height,
        width: double.infinity,
        alignment: Alignment.topCenter,
        padding: const EdgeInsets.only(top: 10),
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.95), color.withValues(alpha: 0.35)],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
          boxShadow: [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 16)],
        ),
        child: Text(
          '${entry.rank}',
          style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Royal.night),
        ),
      ),
    ],
  );
}
