import 'dart:collection';

import '../models/game.dart';
import '../models/question.dart';
import 'content.dart';

/// Real mazes: corridors with dead ends (not open fields), from 3×3 to 8×8,
/// and mazes where several friends go home at once without crossing paths.

const mazeHeroes = [('🐰', '🥕'), ('🐶', '🦴'), ('🐝', '🌸'), ('🐭', '🧀'), ('🐒', '🍌'), ('🐱', '🐟')];

List<int> _neighbours(int c, int rows, int cols) {
  final r = c ~/ cols, col = c % cols;
  return [if (r > 0) c - cols, if (r < rows - 1) c + cols, if (col > 0) c - 1, if (col < cols - 1) c + 1];
}

/// Shortest distance (in steps) from [start] to every reachable open cell.
Map<int, int> mazeDistances(int rows, int cols, Set<int> open, int start) {
  final dist = {start: 0};
  final q = Queue<int>()..add(start);
  while (q.isNotEmpty) {
    final c = q.removeFirst();
    for (final n in _neighbours(c, rows, cols)) {
      if (open.contains(n) && !dist.containsKey(n)) {
        dist[n] = dist[c]! + 1;
        q.add(n);
      }
    }
  }
  return dist;
}

/// Carves corridors from [start]: a cell opens only if it touches exactly one
/// open cell, so the open cells form a tree (dead ends, one way through).
/// [loops] opens a few extra walls so bigger mazes have more than one way.
Set<int> carveMaze(G g, int rows, int cols, int start, {double loops = 0}) {
  final open = {start};
  final stack = [start];
  while (stack.isNotEmpty) {
    final c = stack.last;
    final next = [
      for (final n in _neighbours(c, rows, cols))
        if (!open.contains(n) && _neighbours(n, rows, cols).where(open.contains).length == 1) n,
    ];
    if (next.isEmpty) {
      stack.removeLast();
      continue;
    }
    final n = g.pick(next);
    open.add(n);
    stack.add(n);
  }
  if (loops > 0) {
    for (var c = 0; c < rows * cols; c++) {
      if (!open.contains(c) && _neighbours(c, rows, cols).where(open.contains).length >= 2 && g.chance(loops)) open.add(c);
    }
  }
  return open;
}

/// One friend through a corridor maze of [rows]×[cols], from a corner to
/// the open square farthest away.
Question corridorMaze(G g, int rows, int cols) {
  final start = g.pick([0, cols - 1, (rows - 1) * cols, rows * cols - 1]);
  late Set<int> open;
  late int goal;
  for (var attempt = 0; attempt < 30; attempt++) {
    open = carveMaze(g, rows, cols, start, loops: rows >= 6 ? 0.08 : 0);
    final dist = mazeDistances(rows, cols, open, start);
    final far = dist.values.reduce((a, b) => a > b ? a : b);
    goal = g.pick([
      for (final e in dist.entries)
        if (e.value >= far - (rows >= 6 ? 1 : 0)) e.key,
    ]);
    if (far >= rows + cols - 3) break;
  }
  final hero = g.pick(mazeHeroes);
  final cells = [
    for (var i = 0; i < rows * cols; i++)
      if (i == start) hero.$1 else if (i == goal) hero.$2 else if (open.contains(i)) '' else '🌳',
  ];
  return PathQuestion(
    prompt: g.t(
      'Kéo hoặc chạm từng ô để đưa ${hero.$1} tới ${hero.$2}. Cẩn thận ngõ cụt nhé!',
      'Drag or tap the squares to lead ${hero.$1} to ${hero.$2}. Watch out for dead ends!',
    ),
    speech: g.t(
      'Bé hãy đưa ${nameOf(g, hero.$1)} tới ${nameOf(g, hero.$2)}. Cẩn thận ngõ cụt nhé',
      'Lead the ${nameOf(g, hero.$1)} to the ${nameOf(g, hero.$2)}. Watch out for dead ends',
    ),
    explain: g.t(
      'Mê cung $rows×$cols: đường ngắn nhất dài ${mazeDistances(rows, cols, open, start)[goal]} bước.',
      'A $rows×$cols maze: the shortest way is ${mazeDistances(rows, cols, open, start)[goal]} steps.',
    ),
    rows: rows,
    cols: cols,
    cells: cells,
    start: start,
    goal: goal,
    rule: PathRule.open,
    walker: hero.$1,
    goalIcon: hero.$2,
  );
}

/// [k] friends on an [n]×[n] grid, each to its own goal, paths not crossing.
/// Built from [k] random paths that do not touch, so it can always be
/// solved; trees then fill some of the unused squares.
Question multiMaze(G g, int n, int k) {
  final minLen = n;
  final maxLen = n * 2;
  List<List<int>>? paths;
  for (var attempt = 0; attempt < 300 && paths == null; attempt++) {
    final used = <int>{};
    final got = <List<int>>[];
    for (var p = 0; p < k; p++) {
      final walk = _walk(g, n, used, g.range(minLen, maxLen));
      if (walk == null) break;
      // Ends far enough apart that the way is not obvious.
      final a = walk.first, b = walk.last;
      if ((a ~/ n - b ~/ n).abs() + (a % n - b % n).abs() < n - 1) break;
      got.add(walk);
      used.addAll(walk);
    }
    if (got.length == k) paths = got;
  }
  paths ??= _fallbackPaths(n, k);
  final used = {for (final p in paths) ...p};
  final walls = <int>{
    for (var c = 0; c < n * n; c++)
      if (!used.contains(c) && g.chance(n <= 4 ? 0.25 : 0.35)) c,
  };
  final heroes = g.sample(mazeHeroes, k);
  final pairs = [for (var i = 0; i < k; i++) (paths[i].first, paths[i].last, heroes[i].$1, heroes[i].$2)];
  final viList = [for (final h in heroes) '${nameOf(g, h.$1)} về ${nameOf(g, h.$2)}'].join(', ');
  final enList = [for (final h in heroes) 'the ${nameOf(g, h.$1)} to the ${nameOf(g, h.$2)}'].join(', ');
  return MultiPathQuestion(
    prompt: g.t('Kéo từng bạn về đúng đích của mình. Các đường không được cắt nhau!', 'Drag each friend to its own goal. The paths must not cross!'),
    speech: g.t('Bé hãy kéo $viList. Các đường không được cắt nhau nhé', 'Drag $enList. The paths must not cross'),
    explain: g.t('Mỗi bạn một đường riêng, không chung ô nào.', 'Each friend has its own path, never sharing a square.'),
    rows: n,
    cols: n,
    walls: walls,
    pairs: pairs,
    solution: paths,
  );
}

/// A random self-avoiding walk of [len] cells on free squares, or null.
List<int>? _walk(G g, int n, Set<int> used, int len) {
  final free = [
    for (var c = 0; c < n * n; c++)
      if (!used.contains(c)) c,
  ];
  if (free.length < len) return null;
  for (var t = 0; t < 20; t++) {
    final path = [g.pick(free)];
    final seen = {...used, path.first};
    var budget = 400;
    bool dfs() {
      if (path.length >= len) return true;
      if (--budget <= 0) return false;
      for (final nb in g.shuffled(_neighbours(path.last, n, n))) {
        if (seen.contains(nb)) continue;
        seen.add(nb);
        path.add(nb);
        if (dfs()) return true;
        path.removeLast();
        seen.remove(nb);
      }
      return false;
    }

    if (dfs()) return path;
  }
  return null;
}

/// Straight rows, one per friend (only if random walks all failed).
List<List<int>> _fallbackPaths(int n, int k) => [
  for (var i = 0; i < k; i++) [for (var c = 0; c < n; c++) (i * 2) * n + c],
];

/// A maze for the practice mix: harder and with more friends for older
/// children (by [G.age]); [minSize]..[maxSize] bound the grid.
Question mazeFor(G g, {required int minSize, required int maxSize, double multi = 0.35, int maxFriends = 3}) {
  final last = g.age?.lastLevel ?? 14;
  final top = last <= 2 ? minSize + 1 : (last <= 6 ? (minSize + maxSize) ~/ 2 + 1 : maxSize);
  final n = g.range(minSize, top.clamp(minSize, maxSize));
  if (n >= 4 && g.chance(multi)) {
    final k = n >= 6 && maxFriends >= 3 && last > 6 ? g.range(2, 3) : 2;
    return multiMaze(g, n, k);
  }
  return corridorMaze(g, n, n);
}
