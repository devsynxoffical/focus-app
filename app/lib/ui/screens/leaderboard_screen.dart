import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../state/account_store.dart';
import '../theme.dart';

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
      appBar: AppBar(title: const Text('Leaderboard')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: SegmentedButton<String>(
            segments: const [ButtonSegment(value: 'week', label: Text('This week')), ButtonSegment(value: 'all', label: Text('All time'))],
            selected: {_period},
            onSelectionChanged: (s) {
              setState(() => (_period = s.first, _entries = null));
              _load();
            },
          ),
        ),
        ListTile(
          title: const Text('You'),
          subtitle: Text(formatMinutes(_myMinutes)),
          trailing: Text(_myRank == null ? 'Unranked' : '#$_myRank', style: Theme.of(context).textTheme.titleMedium),
        ),
        const Divider(),
        Expanded(
          child: entries == null
              ? Center(
                  child: _error == null
                      ? const CircularProgressIndicator()
                      : TextButton(onPressed: _load, child: Text('$_error\nTap to retry', textAlign: TextAlign.center)),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: entries.isEmpty
                      ? ListView(children: const [Padding(padding: EdgeInsets.all(24), child: Text('No finished sessions yet. Be the first!', textAlign: TextAlign.center))])
                      : ListView.builder(
                          itemCount: entries.length,
                          itemBuilder: (_, i) {
                            final e = entries[i];
                            return ListTile(
                              selected: e.isMe,
                              leading: CircleAvatar(child: Text('${e.rank}')),
                              title: Text(e.name),
                              trailing: Text(formatMinutes(e.minutes)),
                            );
                          },
                        ),
                ),
        ),
      ]),
    );
  }
}
