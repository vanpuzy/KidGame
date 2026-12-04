/// Age groups: which levels suit a child, and how hard the questions taken
/// from the books should be (`do_kho` 1 easy, 2 medium, 3 hard).
class AgeBand {
  const AgeBand({
    required this.id,
    required this.ages,
    required this.name,
    required this.icon,
    required this.firstLevel,
    required this.lastLevel,
    required this.difficulties,
  });

  final int id;

  /// e.g. '3–4 tuổi'.
  final String ages;

  /// Kindergarten class name (Mầm, Chồi, Lá...).
  final String name;
  final String icon;

  /// Levels made for this age (1-based, inclusive). Levels below are open
  /// to play freely; levels above unlock one game at a time as usual.
  final int firstLevel;
  final int lastLevel;

  /// `do_kho` values of book questions given to this age.
  final Set<int> difficulties;

  String get label => '$icon $ages';

  bool allows(int? difficulty) => difficulty == null || difficulties.contains(difficulty);

  static AgeBand? byId(int? id) => id == null || id < 0 || id >= all.length ? null : all[id];

  /// The age group a level was made for.
  static AgeBand forLevel(int level) => all.lastWhere((b) => b.firstLevel <= level, orElse: () => all.first);

  static const all = [
    AgeBand(id: 0, ages: '3–4 tuổi', name: 'Lớp Mầm', icon: '🐣', firstLevel: 1, lastLevel: 2, difficulties: {1}),
    AgeBand(id: 1, ages: '4–5 tuổi', name: 'Lớp Chồi', icon: '🌱', firstLevel: 3, lastLevel: 6, difficulties: {1, 2}),
    AgeBand(id: 2, ages: '5–6 tuổi', name: 'Lớp Lá', icon: '🍀', firstLevel: 7, lastLevel: 9, difficulties: {2, 3}),
    AgeBand(id: 3, ages: '6 tuổi', name: 'Chuẩn bị vào lớp 1', icon: '🎒', firstLevel: 10, lastLevel: 12, difficulties: {2, 3}),
    AgeBand(id: 4, ages: '6–7 tuổi', name: 'Lớp 1', icon: '🏫', firstLevel: 13, lastLevel: 14, difficulties: {2, 3}),
  ];
}
