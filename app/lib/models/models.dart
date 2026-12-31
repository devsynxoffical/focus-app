DateTime? _date(Object? v) => v == null ? null : DateTime.parse(v as String);

class User {
  const User({required this.id, required this.email, required this.name, required this.coins, required this.gems, required this.chestProgress});

  factory User.fromJson(Map<String, dynamic> j) => User(
        id: j['id'] as String,
        email: j['email'] as String?,
        name: j['name'] as String? ?? '',
        coins: j['coins'] as int,
        gems: j['gems'] as int,
        chestProgress: j['chestProgress'] as int,
      );

  final String id;
  final String? email;
  final String name;
  final int coins;
  final int gems;
  final int chestProgress;

  String get displayName => name.trim().isNotEmpty ? name : 'Player';
}

class Stats {
  const Stats({this.totalMinutes = 0, this.sessionsCompleted = 0, this.streakDays = 0, this.realmLevel = 0});

  factory Stats.fromJson(Map<String, dynamic> j) => Stats(
        totalMinutes: j['totalMinutes'] as int,
        sessionsCompleted: j['sessionsCompleted'] as int,
        streakDays: j['streakDays'] as int,
        realmLevel: j['realmLevel'] as int,
      );

  final int totalMinutes;
  final int sessionsCompleted;
  final int streakDays;
  final int realmLevel;
}

class FocusSession {
  const FocusSession({
    required this.id,
    required this.plannedMinutes,
    required this.startedAt,
    this.endedAt,
    this.minutes = 0,
    required this.status,
    this.coinsEarned = 0,
  });

  factory FocusSession.fromJson(Map<String, dynamic> j) => FocusSession(
        id: j['id'] as String,
        plannedMinutes: j['plannedMinutes'] as int,
        startedAt: _date(j['startedAt'])!,
        endedAt: _date(j['endedAt']),
        minutes: j['minutes'] as int? ?? 0,
        status: j['status'] as String,
        coinsEarned: j['coinsEarned'] as int? ?? 0,
      );

  final String id;
  final int plannedMinutes;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int minutes;
  final String status;
  final int coinsEarned;

  bool get completed => status == 'completed';
  DateTime get endsAt => startedAt.add(Duration(minutes: plannedMinutes));

  /// Time left at [now] (server-adjusted), never negative.
  Duration remaining(DateTime now) {
    final left = endsAt.difference(now);
    return left.isNegative ? Duration.zero : left;
  }

  /// 0.0 at start, 1.0 when the planned time is over.
  double progress(DateTime now) {
    final total = plannedMinutes * 60;
    final done = now.difference(startedAt).inSeconds.clamp(0, total);
    return total == 0 ? 1 : done / total;
  }
}

class Cost {
  const Cost(this.coins, this.gems);
  factory Cost.fromJson(Map<String, dynamic> j) => Cost(j['coins'] as int, j['gems'] as int);
  final int coins;
  final int gems;
}

class Placement {
  const Placement({required this.id, required this.kind, required this.key, required this.level, required this.x, required this.y});

  factory Placement.fromJson(Map<String, dynamic> j) => Placement(
        id: j['id'] as String,
        kind: j['kind'] as String,
        key: j['key'] as String,
        level: j['level'] as int,
        x: j['x'] as int,
        y: j['y'] as int,
      );

  final String id;
  final String kind;
  final String key;
  final int level;
  final int x;
  final int y;

  bool get isBuilding => kind == 'building';
}

class BuildingType {
  const BuildingType({required this.key, required this.name, required this.unlockLevel, required this.unlocked, required this.cost});

  factory BuildingType.fromJson(Map<String, dynamic> j) => BuildingType(
        key: j['key'] as String,
        name: j['name'] as String,
        unlockLevel: j['unlockLevel'] as int,
        unlocked: j['unlocked'] as bool,
        cost: Cost.fromJson(j['cost'] as Map<String, dynamic>),
      );

  final String key;
  final String name;
  final int unlockLevel;
  final bool unlocked;
  final Cost cost;
}

class InventoryItem {
  const InventoryItem({required this.key, required this.name, required this.quantity});
  factory InventoryItem.fromJson(Map<String, dynamic> j) =>
      InventoryItem(key: j['key'] as String, name: j['name'] as String, quantity: j['quantity'] as int);
  final String key;
  final String name;
  final int quantity;
}

class Realm {
  const Realm({required this.gridSize, required this.maxLevel, required this.realmLevel, required this.placements, required this.buildings, required this.inventory});

  factory Realm.fromJson(Map<String, dynamic> j) => Realm(
        gridSize: j['gridSize'] as int,
        maxLevel: j['maxLevel'] as int,
        realmLevel: j['realmLevel'] as int,
        placements: [for (final p in j['placements'] as List) Placement.fromJson(p as Map<String, dynamic>)],
        buildings: [for (final b in j['buildings'] as List) BuildingType.fromJson(b as Map<String, dynamic>)],
        inventory: [for (final i in j['inventory'] as List) InventoryItem.fromJson(i as Map<String, dynamic>)],
      );

  final int gridSize;
  final int maxLevel;
  final int realmLevel;
  final List<Placement> placements;
  final List<BuildingType> buildings;
  final List<InventoryItem> inventory;

  Placement? at(int x, int y) {
    for (final p in placements) {
      if (p.x == x && p.y == y) return p;
    }
    return null;
  }

  BuildingType? building(String key) {
    for (final b in buildings) {
      if (b.key == key) return b;
    }
    return null;
  }

  /// Cost to raise [p] by one level (base cost times the next level).
  Cost? upgradeCost(Placement p) {
    final b = building(p.key);
    if (b == null || p.level >= maxLevel) return null;
    return Cost(b.cost.coins * (p.level + 1), b.cost.gems * (p.level + 1));
  }
}

class ChestReward {
  const ChestReward({required this.coins, required this.gems, this.itemName, this.itemRarity});
  factory ChestReward.fromJson(Map<String, dynamic> j) {
    final item = j['item'] as Map<String, dynamic>?;
    return ChestReward(
      coins: j['coins'] as int,
      gems: j['gems'] as int,
      itemName: item?['name'] as String?,
      itemRarity: item?['rarity'] as String?,
    );
  }
  final int coins;
  final int gems;
  final String? itemName;
  final String? itemRarity;
}

class Chest {
  const Chest({required this.id, required this.earnedAt, this.openedAt, this.reward});
  factory Chest.fromJson(Map<String, dynamic> j) => Chest(
        id: j['id'] as String,
        earnedAt: _date(j['earnedAt'])!,
        openedAt: _date(j['openedAt']),
        reward: j['reward'] == null ? null : ChestReward.fromJson(j['reward'] as Map<String, dynamic>),
      );
  final String id;
  final DateTime earnedAt;
  final DateTime? openedAt;
  final ChestReward? reward;
  bool get isOpen => openedAt != null;
}

class LeaderboardEntry {
  const LeaderboardEntry({required this.rank, required this.name, required this.minutes, required this.isMe});
  factory LeaderboardEntry.fromJson(Map<String, dynamic> j) => LeaderboardEntry(
        rank: j['rank'] as int,
        name: j['name'] as String,
        minutes: j['minutes'] as int,
        isMe: j['isMe'] as bool,
      );
  final int rank;
  final String name;
  final int minutes;
  final bool isMe;
}
