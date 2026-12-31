import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/focus_controller.dart';
import '../theme.dart';
import '../widgets/balance.dart';

const _lengths = [15, 25, 45, 60, 90];

class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key});

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> {
  int _minutes = 25;

  Future<void> _start(FocusController focus) async {
    try {
      await focus.start(_minutes);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _giveUp(FocusController focus) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Give up this session?'),
        content: const Text('You keep half the coins for the time so far, but it will not count toward your next chest.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep going')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Give up')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await focus.finish();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _toggleBlocking(FocusController focus, bool enable) async {
    if (!enable) return focus.setBlocking(false);
    final st = focus.screenTime;
    final authorized = await st.isAuthorized() || await st.requestAuthorization();
    if (!authorized) {
      if (mounted) showError(context, 'Allow Screen Time access in the prompt to block apps.');
      return;
    }
    final picked = await st.hasSelection() || await st.pickApps();
    focus.setBlocking(picked);
  }

  @override
  Widget build(BuildContext context) {
    final focus = context.watch<FocusController>();
    final theme = Theme.of(context);
    final result = focus.lastResult;

    return Scaffold(
      appBar: AppBar(title: const Text('Focus'), actions: const [Balance()]),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: SizedBox.square(
                dimension: 240,
                child: Stack(fit: StackFit.expand, children: [
                  CircularProgressIndicator(
                    value: focus.running ? focus.progress : 0,
                    strokeWidth: 14,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  ),
                  Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(
                        focus.running ? formatClock(focus.remaining) : formatClock(Duration(minutes: _minutes)),
                        style: theme.textTheme.displayMedium?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                      ),
                      Text(focus.running ? 'Stay focused' : 'Ready', style: theme.textTheme.titleMedium),
                    ]),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 32),
            if (result != null) ...[
              _ResultCard(result: result, onClose: focus.clearResult),
              const SizedBox(height: 24),
            ],
            if (!focus.running) ...[
              Text('Session length', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final m in _lengths)
                  ChoiceChip(label: Text('$m min'), selected: _minutes == m, onSelected: (_) => setState(() => _minutes = m)),
              ]),
              if (focus.screenTime.isSupported) ...[
                const SizedBox(height: 16),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Block distracting apps'),
                  subtitle: const Text('Uses Screen Time while the session runs'),
                  value: focus.blockingEnabled,
                  onChanged: (v) => _toggleBlocking(focus, v),
                ),
                if (focus.blockingEnabled)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(onPressed: () => focus.screenTime.pickApps(), child: const Text('Change blocked apps')),
                  ),
              ],
              const SizedBox(height: 16),
              FilledButton(onPressed: focus.busy ? null : () => _start(focus), child: const Text('Start focusing')),
              const SizedBox(height: 12),
              Text(
                'Earn 2 coins per minute, plus 20% when you finish. Every hour of finished focus earns a chest.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ] else
              OutlinedButton(onPressed: focus.busy ? null : () => _giveUp(focus), child: const Text('Give up')),
          ],
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result, required this.onClose});
  final FocusResult result;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final s = result.session;
    final title = s.completed ? 'Session complete' : 'Session ended early';
    return Card(
      child: ListTile(
        leading: Icon(s.completed ? Icons.check_circle : Icons.timelapse, color: s.completed ? Colors.green : null),
        title: Text(title),
        subtitle: Text([
          '${formatMinutes(s.minutes)} focused, +${s.coinsEarned} coins',
          if (result.chestsEarned > 0) 'You earned ${result.chestsEarned == 1 ? 'a chest' : '${result.chestsEarned} chests'}!',
        ].join('\n')),
        trailing: IconButton(icon: const Icon(Icons.close), onPressed: onClose, tooltip: 'Dismiss'),
      ),
    );
  }
}
