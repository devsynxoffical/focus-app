import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/account_store.dart';
import '../theme.dart';
import 'royal.dart';

/// Coins and gems of the signed-in user, for app bars.
class Balance extends StatelessWidget {
  const Balance({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AccountStore>().user;
    if (user == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(right: 16),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Royal.night.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Royal.gold.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CoinIcon(),
          const SizedBox(width: 6),
          Text(
            '${user.coins}',
            semanticsLabel: '${user.coins} coins',
            style: const TextStyle(fontWeight: FontWeight.w700, color: Royal.goldLight),
          ),
          const SizedBox(width: 12),
          const GemIcon(),
          const SizedBox(width: 4),
          Text(
            '${user.gems}',
            semanticsLabel: '${user.gems} gems',
            style: const TextStyle(fontWeight: FontWeight.w700, color: gem),
          ),
        ],
      ),
    );
  }
}

class CostLabel extends StatelessWidget {
  const CostLabel({super.key, required this.coins, required this.gems, this.size = 15});
  final int coins;
  final int gems;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      CoinIcon(size: size),
      Text(' $coins', style: const TextStyle(fontWeight: FontWeight.w600)),
      if (gems > 0) ...[
        const SizedBox(width: 10),
        GemIcon(size: size),
        Text(' $gems', style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ],
  );
}
