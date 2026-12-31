import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../models/models.dart';
import '../../state/account_store.dart';
import '../theme.dart';
import '../widgets/balance.dart';
import '../widgets/royal.dart';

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
      child: ListView(
        shrinkWrap: true,
        children: [
          const Padding(padding: EdgeInsets.fromLTRB(20, 0, 20, 8), child: SectionLabel('Build')),
          for (final b in realm.buildings)
            ListTile(
              leading: _SheetIcon(iconFor(b.key)),
              title: Text(b.name),
              subtitle: b.unlocked ? CostLabel(coins: b.cost.coins, gems: b.cost.gems) : Text('Unlocks at realm level ${b.unlockLevel}'),
              enabled: b.unlocked && user.coins >= b.cost.coins && user.gems >= b.cost.gems,
              onTap: () => _act(_api.post('/realm/build', {'key': b.key, 'x': x, 'y': y})),
            ),
          if (realm.inventory.isNotEmpty) ...[
            const Divider(),
            const Padding(padding: EdgeInsets.fromLTRB(20, 8, 20, 8), child: SectionLabel('Place decoration')),
            for (final i in realm.inventory)
              ListTile(
                leading: _SheetIcon(iconFor(i.key)),
                title: Text(i.name),
                trailing: Text('x${i.quantity}'),
                onTap: () => _act(_api.post('/realm/place', {'itemKey': i.key, 'x': x, 'y': y})),
              ),
          ],
        ],
      ),
    );
  }

  Widget _placementSheet(Realm realm, Placement p) {
    final user = context.read<AccountStore>().user!;
    final name = p.isBuilding ? (realm.building(p.key)?.name ?? p.key) : p.key[0].toUpperCase() + p.key.substring(1);
    final cost = realm.upgradeCost(p);
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: _SheetIcon(iconFor(p.key), size: 52),
            title: Text(name, style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Royal.goldLight)),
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
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final realm = _realm;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('REALM'), actions: const [Balance()]),
      body: realm == null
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
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        const Crest(size: 44),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Realm level ${realm.realmLevel}', style: theme.textTheme.titleLarge?.copyWith(color: Royal.goldLight)),
                              const SizedBox(height: 2),
                              Text(_nextUnlock(realm), style: theme.textTheme.bodySmall?.copyWith(color: Royal.muted)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _RealmMap(realm: realm, onTap: _openTile),
                  const SizedBox(height: 12),
                  Text(
                    'Tap an empty plot to build. Tap a building to upgrade it.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(color: Royal.muted),
                  ),
                ],
              ),
            ),
    );
  }

  String _nextUnlock(Realm realm) {
    final locked = realm.buildings.where((b) => !b.unlocked).toList()..sort((a, b) => a.unlockLevel.compareTo(b.unlockLevel));
    if (locked.isEmpty) return 'Every building is unlocked';
    final next = locked.first;
    return '${next.name} unlocks at level ${next.unlockLevel}';
  }
}

class _RealmMap extends StatelessWidget {
  const _RealmMap({required this.realm, required this.onTap});
  final Realm realm;
  final void Function(int x, int y) onTap;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      gradient: Royal.goldGradient,
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 24, offset: const Offset(0, 10))],
    ),
    child: Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        gradient: const RadialGradient(colors: [Royal.emeraldLight, Royal.emerald], radius: 1.1),
      ),
      child: AspectRatio(
        aspectRatio: 1,
        child: GridView.count(
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: realm.gridSize,
          mainAxisSpacing: 5,
          crossAxisSpacing: 5,
          children: [
            for (var y = 0; y < realm.gridSize; y++)
              for (var x = 0; x < realm.gridSize; x++) _Tile(placement: realm.at(x, y), onTap: () => onTap(x, y)),
          ],
        ),
      ),
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.placement, required this.onTap});
  final Placement? placement;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = placement;
    final building = p?.isBuilding ?? false;
    return Semantics(
      button: true,
      label: p == null ? 'Empty plot' : '${p.key}${building ? ', level ${p.level}' : ''}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            color: p == null ? Colors.black.withValues(alpha: 0.12) : null,
            gradient: p == null
                ? null
                : building
                ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Royal.navyLight, Royal.night])
                : LinearGradient(colors: [Royal.emeraldLight, Royal.emerald.withValues(alpha: 0.9)]),
            border: Border.all(
              color: p == null ? Colors.white.withValues(alpha: 0.10) : Royal.gold.withValues(alpha: building ? 0.9 : 0.5),
              width: building ? 1.3 : 1,
            ),
            boxShadow: building ? [BoxShadow(color: Colors.black.withValues(alpha: 0.4), blurRadius: 6, offset: const Offset(0, 3))] : null,
          ),
          child: p == null
              ? Icon(Icons.add, size: 16, color: Colors.white.withValues(alpha: 0.25))
              : Stack(
                  children: [
                    Center(
                      child: ShaderMask(
                        shaderCallback: (r) => Royal.goldGradient.createShader(r),
                        child: Icon(iconFor(p.key), color: Colors.white, size: building ? 28 : 24),
                      ),
                    ),
                    if (building)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 3,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var i = 0; i < p.level; i++)
                              Container(
                                width: 4,
                                height: 4,
                                margin: const EdgeInsets.symmetric(horizontal: 1),
                                decoration: const BoxDecoration(color: Royal.goldLight, shape: BoxShape.circle),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _SheetIcon extends StatelessWidget {
  const _SheetIcon(this.icon, {this.size = 42});
  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size * 0.28),
      gradient: const LinearGradient(colors: [Royal.navyLight, Royal.night]),
      border: Border.all(color: Royal.gold.withValues(alpha: 0.6)),
    ),
    child: Icon(icon, color: Royal.goldLight, size: size * 0.55),
  );
}
