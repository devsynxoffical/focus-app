import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/account_store.dart';
import '../../state/focus_controller.dart';
import '../theme.dart';
import '../widgets/balance.dart';
import '../widgets/royal.dart';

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
    final account = context.watch<AccountStore>();
    final user = account.user;
    final theme = Theme.of(context);
    final result = focus.lastResult;
    final total = focus.session != null ? Duration(minutes: focus.session!.plannedMinutes) : Duration(minutes: _minutes);

    return Scaffold(
      appBar: AppBar(title: const Text('Focus'), actions: const [Balance()]),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            if (user != null) ...[
              Text('Welcome back, ${user.displayName}', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
              Text(
                'Your kingdom grows while you focus.',
                style: theme.textTheme.bodyMedium?.copyWith(color: Royal.parchment.withValues(alpha: 0.8)),
              ),
              const SizedBox(height: 12),
            ],
            Center(
              child: _FocusDial(
                progress: focus.running ? focus.progress : 0,
                label: formatClock(focus.running ? focus.remaining : total),
                caption: focus.running ? 'Hold the line' : 'Ready',
              ),
            ),
            const SizedBox(height: 24),
            if (result != null) ...[_ResultCard(result: result, onClose: focus.clearResult), const SizedBox(height: 20)],
            if (!focus.running) ...[
              Row(
                children: [
                  Expanded(
                    child: _StatCard(art: 'tree', value: '${account.stats.streakDays}', label: 'day streak'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(art: 'chest_closed', value: '${user?.chestProgress ?? 0}/60', label: 'next chest'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(art: 'keep', value: '${account.stats.realmLevel}', label: 'realm level'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              RoyalPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionLabel('Session length'),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (final m in _lengths)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3),
                              child: _LengthChip(minutes: m, selected: _minutes == m, onTap: () => setState(() => _minutes = m)),
                            ),
                          ),
                      ],
                    ),
                    if (focus.screenTime.isSupported) ...[
                      const SizedBox(height: 8),
                      const Divider(),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        secondary: const Icon(Icons.shield_outlined, color: Royal.goldLight),
                        title: const Text('Guard against distractions', style: TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: const Text('Blocks chosen apps with Screen Time', style: TextStyle(color: Royal.muted)),
                        value: focus.blockingEnabled,
                        onChanged: (v) => _toggleBlocking(focus, v),
                      ),
                      if (focus.blockingEnabled)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () => focus.screenTime.pickApps(),
                            icon: const Icon(Icons.tune, size: 18),
                            label: const Text('Choose blocked apps'),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Animated.pulse(
                amount: 0.02,
                child: GoldButton(label: 'Begin Focus', icon: Icons.play_arrow_rounded, onPressed: focus.busy ? null : () => _start(focus)),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CoinIcon(size: 15),
                  const SizedBox(width: 6),
                  Text(
                    '+${(_minutes * 2.4).round()} gold for a finished session',
                    style: theme.textTheme.bodySmall?.copyWith(color: Royal.muted),
                  ),
                ],
              ),
            ] else ...[
              RoyalPanel(
                child: Row(
                  children: [
                    const Icon(Icons.shield, color: Royal.goldLight),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        focus.blockingEnabled
                            ? 'Your walls are up. Distracting apps are blocked.'
                            : 'Stay with it. Your reward grows every minute.',
                        style: const TextStyle(fontFamily: Royal.serif, fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              OutlinedButton(
                onPressed: focus.busy ? null : () => _giveUp(focus),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Royal.muted,
                  side: BorderSide(color: Royal.muted.withValues(alpha: 0.5)),
                ),
                child: const Text('Give up'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.art, required this.value, required this.label});
  final String art;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => RoyalPanel(
    padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
    child: Column(
      children: [
        Art(art, size: 46),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: Royal.goldLight),
        ),
        Text(label, style: const TextStyle(fontSize: 11, color: Royal.muted)),
      ],
    ),
  );
}

class _LengthChip extends StatelessWidget {
  const _LengthChip({required this.minutes, required this.selected, required this.onTap});
  final int minutes;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: '$minutes minutes',
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: selected ? Royal.goldGradient : null,
          color: selected ? null : Royal.night.withValues(alpha: 0.5),
          border: Border.all(color: Royal.gold.withValues(alpha: selected ? 1 : 0.35)),
        ),
        child: Column(
          children: [
            Text(
              '$minutes',
              style: TextStyle(
                fontFamily: Royal.display,
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: selected ? Royal.night : Royal.parchment,
              ),
            ),
            Text('min', style: TextStyle(fontSize: 11, color: selected ? Royal.night : Royal.muted)),
          ],
        ),
      ),
    ),
  );
}

class _FocusDial extends StatelessWidget {
  const _FocusDial({required this.progress, required this.label, required this.caption});
  final double progress;
  final String label;
  final String caption;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 280,
    child: CustomPaint(
      painter: _DialPainter(progress),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Animated.float(amount: 5, child: Art('island', size: 96)),
            Text(
              label,
              style: const TextStyle(
                fontFamily: Royal.display,
                fontWeight: FontWeight.w700,
                fontSize: 42,
                color: Royal.parchment,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            Text(
              caption.toUpperCase(),
              style: const TextStyle(letterSpacing: 3, fontSize: 12, color: Royal.goldLight, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    ),
  );
}

class _DialPainter extends CustomPainter {
  _DialPainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;

    // Ticks around the dial.
    final tick = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < 60; i++) {
      final a = -math.pi / 2 + i * math.pi / 30;
      final major = i % 5 == 0;
      final done = i / 60 < progress;
      tick
        ..strokeWidth = major ? 2.4 : 1.2
        ..color = done ? Royal.goldLight : Royal.gold.withValues(alpha: major ? 0.5 : 0.22);
      final outer = r - 2;
      final inner = r - (major ? 14 : 9);
      canvas.drawLine(c + Offset(math.cos(a), math.sin(a)) * inner, c + Offset(math.cos(a), math.sin(a)) * outer, tick);
    }

    // Face.
    final face = r - 26;
    canvas.drawCircle(
      c,
      face,
      Paint()
        ..shader = RadialGradient(colors: [Royal.navyLight, Royal.night.withValues(alpha: 0.95)])
            .createShader(Rect.fromCircle(center: c, radius: face)),
    );
    canvas.drawCircle(
      c,
      face,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Royal.gold.withValues(alpha: 0.4),
    );

    // Progress arc.
    final arcR = r - 20;
    final rect = Rect.fromCircle(center: c, radius: arcR);
    canvas.drawCircle(
      c,
      arcR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = Royal.night,
    );
    if (progress > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round
          ..shader = const SweepGradient(
            startAngle: -math.pi / 2,
            endAngle: 3 * math.pi / 2,
            colors: [Royal.goldDark, Royal.gold, Royal.goldLight],
            transform: GradientRotation(-math.pi / 2),
          ).createShader(rect),
      );
      final a = -math.pi / 2 + 2 * math.pi * progress;
      final dot = c + Offset(math.cos(a), math.sin(a)) * arcR;
      canvas.drawCircle(dot, 9, Paint()..color = Royal.gold.withValues(alpha: 0.3));
      canvas.drawCircle(dot, 5, Paint()..color = Royal.goldLight);
    }
  }

  @override
  bool shouldRepaint(_DialPainter old) => old.progress != progress;
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result, required this.onClose});
  final FocusResult result;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final s = result.session;
    return RoyalPanel(
      highlight: s.completed,
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
      child: Row(
        children: [
          Icon(s.completed ? Icons.emoji_events : Icons.hourglass_bottom, color: s.completed ? Royal.goldLight : Royal.muted, size: 32),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.completed ? 'Victory' : 'Retreat', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Royal.goldLight)),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text('${formatMinutes(s.minutes)} focused  ·  '),
                    const CoinIcon(size: 14),
                    Text(
                      ' +${s.coinsEarned}',
                      style: const TextStyle(fontWeight: FontWeight.w700, color: Royal.goldLight),
                    ),
                  ],
                ),
                if (result.chestsEarned > 0)
                  Text(
                    result.chestsEarned == 1 ? 'A treasure chest awaits you!' : '${result.chestsEarned} treasure chests await you!',
                    style: const TextStyle(color: Royal.goldLight),
                  ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Royal.muted),
            onPressed: onClose,
            tooltip: 'Dismiss',
          ),
        ],
      ),
    );
  }
}
