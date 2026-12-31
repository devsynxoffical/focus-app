import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/account_store.dart';
import '../theme.dart';

/// Coins and gems of the signed-in user, for app bars.
class Balance extends StatelessWidget {
  const Balance({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AccountStore>().user;
    if (user == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.monetization_on, color: gold, size: 20),
        const SizedBox(width: 4),
        Text('${user.coins}', semanticsLabel: '${user.coins} coins'),
        const SizedBox(width: 12),
        Icon(Icons.diamond, color: Colors.lightBlue.shade300, size: 20),
        const SizedBox(width: 4),
        Text('${user.gems}', semanticsLabel: '${user.gems} gems'),
      ]),
    );
  }
}

class CostLabel extends StatelessWidget {
  const CostLabel({super.key, required this.coins, required this.gems});
  final int coins;
  final int gems;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.monetization_on, color: gold, size: 16),
        Text(' $coins'),
        if (gems > 0) ...[
          const SizedBox(width: 8),
          Icon(Icons.diamond, color: Colors.lightBlue.shade300, size: 16),
          Text(' $gems'),
        ],
      ]);
}
