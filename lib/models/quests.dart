/// Daily quests: three a day, picked from the day's date so they are the
/// same all day and change at midnight.
enum QuestKind { xp, lessons, perfect, correct, practice }

class Quest {
  const Quest({
    required this.id,
    required this.kind,
    required this.icon,
    required this.title,
    required this.target,
    required this.reward,
  });

  final String id;
  final QuestKind kind;
  final String icon;
  final String title;
  final int target;

  /// Gems in the quest chest.
  final int reward;
}

const _pool = [
  Quest(id: 'xp20', kind: QuestKind.xp, icon: '⚡', title: 'Đạt 20 XP', target: 20, reward: 10),
  Quest(id: 'xp40', kind: QuestKind.xp, icon: '⚡', title: 'Đạt 40 XP', target: 40, reward: 15),
  Quest(id: 'xp60', kind: QuestKind.xp, icon: '⚡', title: 'Đạt 60 XP', target: 60, reward: 20),
  Quest(id: 'les2', kind: QuestKind.lessons, icon: '🎮', title: 'Chơi xong 2 trò', target: 2, reward: 10),
  Quest(id: 'les3', kind: QuestKind.lessons, icon: '🎮', title: 'Chơi xong 3 trò', target: 3, reward: 15),
  Quest(id: 'per1', kind: QuestKind.perfect, icon: '⭐', title: 'Được 3 sao trong 1 trò', target: 1, reward: 10),
  Quest(id: 'per2', kind: QuestKind.perfect, icon: '⭐', title: 'Được 3 sao trong 2 trò', target: 2, reward: 20),
  Quest(id: 'cor10', kind: QuestKind.correct, icon: '✅', title: 'Trả lời đúng 10 câu', target: 10, reward: 10),
  Quest(id: 'cor20', kind: QuestKind.correct, icon: '✅', title: 'Trả lời đúng 20 câu', target: 20, reward: 15),
  Quest(id: 'pra1', kind: QuestKind.practice, icon: '🏋️', title: 'Luyện tập 1 lần', target: 1, reward: 10),
];

/// Simple stable hash so the pick does not depend on Dart's String.hashCode.
int _seed(String day) => day.codeUnits.fold(7, (h, c) => (h * 31 + c) & 0x7fffffff);

/// One XP quest plus two quests of other kinds, fixed for [day].
List<Quest> questsFor(String day) {
  var h = _seed(day);
  int next(int n) {
    h = (h * 1103515245 + 12345) & 0x7fffffff;
    return h % n;
  }

  final xp = _pool.where((q) => q.kind == QuestKind.xp).toList();
  final out = [xp[next(xp.length)]];
  final kinds = [QuestKind.lessons, QuestKind.perfect, QuestKind.correct, QuestKind.practice];
  while (out.length < 3) {
    final kind = kinds.removeAt(next(kinds.length));
    final options = _pool.where((q) => q.kind == kind).toList();
    out.add(options[next(options.length)]);
  }
  return out;
}

enum AchievementStat { streak, xp, stars, perfect, levels }

/// A badge with tiers; the value comes from the player's stats.
class Achievement {
  const Achievement({required this.stat, required this.icon, required this.name, required this.unit, required this.tiers});
  final AchievementStat stat;
  final String icon;
  final String name;

  /// e.g. 'ngày liên tiếp' → "Đạt 7 ngày liên tiếp".
  final String unit;
  final List<int> tiers;

  /// Tiers reached (0..tiers.length).
  int level(int value) => tiers.where((t) => value >= t).length;

  /// Next target, or null when every tier is done.
  int? next(int value) => tiers.where((t) => value < t).firstOrNull;
}

const achievements = [
  Achievement(stat: AchievementStat.streak, icon: '🔥', name: 'Chăm chỉ', unit: 'ngày liên tiếp', tiers: [3, 7, 30]),
  Achievement(stat: AchievementStat.xp, icon: '⚡', name: 'Nhà thông thái', unit: 'XP', tiers: [100, 500, 2000]),
  Achievement(stat: AchievementStat.stars, icon: '⭐', name: 'Sao sáng', unit: 'ngôi sao', tiers: [30, 120, 360]),
  Achievement(stat: AchievementStat.perfect, icon: '🏆', name: 'Hoàn hảo', unit: 'lần đạt 3 sao', tiers: [5, 20, 60]),
  Achievement(stat: AchievementStat.levels, icon: '🗺️', name: 'Nhà thám hiểm', unit: 'cấp độ hoàn thành', tiers: [1, 6, 12]),
];
