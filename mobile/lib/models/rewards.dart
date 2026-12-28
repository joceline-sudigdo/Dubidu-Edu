class RewardLevel {
  RewardLevel.fromJson(Map<String, dynamic> json)
    : number = json['level'] as int,
      name = json['name'] as String,
      min = json['min'] as int,
      perk = json['perk'] as String?;

  final int number;
  final String name;

  /// Jumlah ikan yang pernah dikumpulkan untuk mencapai level ini.
  final int min;
  final String? perk;
}

class Reward {
  Reward.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      title = json['title'] as String,
      subtitle = json['subtitle'] as String,
      cost = json['cost'] as int,
      category = json['category'] as String,
      icon = json['icon'] as String,
      minLevel = json['minLevel'] as int? ?? 0;

  final String id;
  final String title;
  final String subtitle;
  final int cost;
  final String category;
  final String icon;
  final int minLevel;
}

class Mission {
  Mission.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      title = json['title'] as String,
      subtitle = json['subtitle'] as String,
      reward = json['reward'] as int,
      actionLabel = json['actionLabel'] as String;

  final String id;
  final String title;
  final String subtitle;
  final int reward;
  final String actionLabel;
}

/// Hadiah yang sudah ditukar.
class Voucher {
  Voucher.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      rewardId = json['rewardId'] as String,
      title = json['rewardTitle'] as String,
      code = json['code'] as String,
      cost = json['cost'] as int,
      redeemedOn = json['redeemedLabel'] as String,
      expiresOn = json['expiresLabel'] as String,
      usable =
          json['status'] == 'ACTIVE' &&
          DateTime.parse(json['expiresAt'] as String).isAfter(DateTime.now());

  final String id;
  final String rewardId;
  final String title;
  final String code;
  final int cost;
  final String redeemedOn;
  final String expiresOn;

  /// Belum dipakai dan belum lewat masa berlakunya.
  final bool usable;
}

/// Isi halaman Doobie Rewards.
class RewardsBoard {
  const RewardsBoard({
    required this.points,
    required this.collected,
    required this.levels,
    required this.levelIndex,
    required this.rewards,
    required this.missions,
    required this.claimed,
    required this.vouchers,
  });

  factory RewardsBoard.fromJson(Map<String, dynamic> json, List<dynamic> vouchers) {
    List<T> list<T>(Object? rows, T Function(Map<String, dynamic>) parse) => [
      for (final row in rows as List) parse(row as Map<String, dynamic>),
    ];
    final levels = list(json['levels'], RewardLevel.fromJson)
      ..sort((a, b) => a.min.compareTo(b.min));
    final collected = json['lifetimePoints'] as int;
    return RewardsBoard(
      points: json['points'] as int,
      collected: collected,
      levels: levels,
      levelIndex: levels
          .lastIndexWhere((level) => collected >= level.min)
          .clamp(0, levels.length - 1),
      rewards: list(json['rewards'], Reward.fromJson),
      missions: list(json['missions'], Mission.fromJson),
      claimed: {...(json['claimedMissions'] as List).cast<String>()},
      vouchers: list(vouchers, Voucher.fromJson),
    );
  }

  /// Ikan yang bisa dibelanjakan.
  final int points;

  /// Semua ikan yang pernah didapat; penentu level, tidak berkurang saat menukar hadiah.
  final int collected;

  /// Dari level terendah.
  final List<RewardLevel> levels;
  final int levelIndex;
  final List<Reward> rewards;
  final List<Mission> missions;

  /// Misi yang sudah diklaim hari ini.
  final Set<String> claimed;

  /// Terbaru lebih dulu.
  final List<Voucher> vouchers;

  RewardLevel get level => levels[levelIndex];

  /// `null` = sudah di level tertinggi.
  RewardLevel? get nextLevel => levels.elementAtOrNull(levelIndex + 1);

  /// Perjalanan ke level berikutnya, 0 sampai 1.
  double get progress => switch (nextLevel) {
    final next? => ((collected - level.min) / (next.min - level.min)).clamp(0, 1),
    null => 1,
  };

  /// Hadiah termahal, dipasang sebagai tujuan menabung.
  Reward? get goal => rewards.isEmpty ? null : rewards.reduce((a, b) => b.cost > a.cost ? b : a);

  bool isLocked(Reward reward) => level.number < reward.minLevel;
}
