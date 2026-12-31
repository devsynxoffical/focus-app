import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../models/models.dart';
import '../../state/account_store.dart';
import '../theme.dart';
import '../widgets/balance.dart';

class RealmScreen extends StatefulWidget {
  const RealmScreen({super.key});

  @override
  State<RealmScreen> createState() => _RealmScreenState();
}

class _RealmScreenState extends State<RealmScreen> {
  Realm? _realm;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  ApiClient get _api => context.read<AccountStore>().api;

  Future<void> _load() async {
    try {
      final realm = Realm.fromJson(await _api.get('/realm'));
      if (mounted) setState(() => (_realm = realm, _error = null));
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _act(Future<Map<String, dynamic>> request) async {
    Navigator.of(context).pop();
    try {
      final res = await request;
      if (res['user'] != null && mounted) context.read<AccountStore>().updateUser(res['user'] as Map<String, dynamic>);
      await _load();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  void _openTile(int x, int y) {
    final realm = _realm!;
    final p = realm.at(x, y);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => p == null ? _emptyTileSheet(realm, x, y) : _placementSheet(realm, p),
    );
  }

  Widget _emptyTileSheet(Realm realm, int x, int y) {
    final user = context.read<AccountStore>().user!;
    return SafeArea(
      child: ListView(shrinkWrap: true, children: [
        const ListTile(title: Text('Build', style: TextStyle(fontWeight: FontWeight.w600))),
        for (final b in realm.buildings)
          ListTile(
            leading: Icon(iconFor(b.key)),
            title: Text(b.name),
            subtitle: b.unlocked ? CostLabel(coins: b.cost.coins, gems: b.cost.gems) : Text('Unlocks at realm level ${b.unlockLevel}'),
            enabled: b.unlocked && user.coins >= b.cost.coins && user.gems >= b.cost.gems,
            onTap: () => _act(_api.post('/realm/build', {'key': b.key, 'x': x, 'y': y})),
          ),
        if (realm.inventory.isNotEmpty) ...[
          const Divider(),
          const ListTile(title: Text('Place decoration', style: TextStyle(fontWeight: FontWeight.w600))),
          for (final i in realm.inventory)
            ListTile(
              leading: Icon(iconFor(i.key)),
              title: Text(i.name),
              trailing: Text('x${i.quantity}'),
              onTap: () => _act(_api.post('/realm/place', {'itemKey': i.key, 'x': x, 'y': y})),
            ),
        ],
      ]),
    );
  }

  Widget _placementSheet(Realm realm, Placement p) {
    final user = context.read<AccountStore>().user!;
    final name = p.isBuilding ? (realm.building(p.key)?.name ?? p.key) : p.key[0].toUpperCase() + p.key.substring(1);
    final cost = realm.upgradeCost(p);
    return SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          leading: Icon(iconFor(p.key), size: 36),
          title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: p.isBuilding ? Text('Level ${p.level} of ${realm.maxLevel}') : const Text('Decoration'),
        ),
        if (p.isBuilding && cost != null)
          ListTile(
            leading: const Icon(Icons.upgrade),
            title: Text('Upgrade to level ${p.level + 1}'),
            subtitle: CostLabel(coins: cost.coins, gems: cost.gems),
            enabled: user.coins >= cost.coins && user.gems >= cost.gems,
            onTap: () => _act(_api.post('/realm/${p.id}/upgrade')),
          ),
        ListTile(
          leading: Icon(p.isBuilding ? Icons.delete_outline : Icons.inventory_2_outlined),
          title: Text(p.isBuilding ? 'Demolish (no refund)' : 'Put back in inventory'),
          onTap: () => _act(_api.delete('/realm/${p.id}')),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final realm = _realm;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Realm'), actions: const [Balance()]),
      body: realm == null
          ? Center(
              child: _error == null
                  ? const CircularProgressIndicator()
                  : TextButton(onPressed: _load, child: Text('$_error\nTap to retry', textAlign: TextAlign.center)),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(padding: const EdgeInsets.all(16), children: [
                Text('Realm level ${realm.realmLevel}', style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                Text('Tap an empty plot to build. Upgrades raise your realm level and unlock new buildings.', style: theme.textTheme.bodySmall),
                const SizedBox(height: 16),
                AspectRatio(
                  aspectRatio: 1,
                  child: GridView.count(
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: realm.gridSize,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                    children: [
                      for (var y = 0; y < realm.gridSize; y++)
                        for (var x = 0; x < realm.gridSize; x++) _Tile(placement: realm.at(x, y), onTap: () => _openTile(x, y)),
                    ],
                  ),
                ),
              ]),
            ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.placement, required this.onTap});
  final Placement? placement;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final p = placement;
    return Material(
      color: p == null ? scheme.surfaceContainerHighest : scheme.primaryContainer,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: p == null
            ? Icon(Icons.add, color: scheme.outline)
            : Stack(children: [
                Center(child: Icon(iconFor(p.key), color: scheme.onPrimaryContainer, size: 28)),
                if (p.isBuilding)
                  Positioned(right: 4, bottom: 2, child: Text('${p.level}', style: TextStyle(fontSize: 11, color: scheme.onPrimaryContainer))),
              ]),
      ),
    );
  }
}
