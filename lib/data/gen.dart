import 'dart:math';

import '../models/game.dart';
import '../models/question.dart';

ChoiceQuestion choice(
  G g, {
  required String prompt,
  required String correct,
  required List<String> wrong,
  String? stimulus,
  bool grid = false,
  String? explain,
  String? speech,
}) {
  final opts = g.shuffled(<String>{correct, ...wrong});
  return ChoiceQuestion(
    prompt: prompt,
    stimulus: stimulus,
    options: opts,
    answer: opts.indexOf(correct),
    grid: grid,
    explain: explain,
    speech: speech,
  );
}

FillBlankQuestion fill(
  G g, {
  required String prompt,
  required String before,
  required String after,
  required String correct,
  required List<String> wrong,
  String? stimulus,
  String? explain,
  String? speech,
  bool inline = false,
}) {
  final opts = g.shuffled(<String>{correct, ...wrong});
  return FillBlankQuestion(
    prompt: prompt,
    before: before,
    after: after,
    options: opts,
    answer: opts.indexOf(correct),
    stimulus: stimulus,
    explain: explain,
    speech: speech,
    inline: inline,
  );
}

ChoiceQuestion trueFalseQ(G g, {required String prompt, required bool answer, String? stimulus, String? explain, String? speech}) =>
    ChoiceQuestion(
      prompt: prompt,
      stimulus: stimulus,
      options: [g.t('✅ Đúng', '✅ True'), g.t('❌ Sai', '❌ False')],
      answer: answer ? 0 : 1,
      explain: explain,
      speech: speech,
    );

/// Nearby wrong numbers.
List<String> numberWrongs(G g, int correct, int count, {int min = 0, int spread = 3}) {
  final s = <int>{};
  var guard = 0;
  while (s.length < count && guard++ < 100) {
    final d = correct + g.range(-spread, spread);
    if (d != correct && d >= min) s.add(d);
  }
  var k = 1;
  while (s.length < count) {
    if (!s.contains(correct + k)) s.add(correct + k);
    k++;
  }
  return s.map((e) => '$e').toList();
}

String rep(String e, int n, {String sep = ''}) => List.filled(n, e).join(sep);

/// Emoji in rows of five, easier to count.
String rows5(String e, int n) {
  final out = <String>[];
  for (var i = 0; i < n; i += 5) {
    out.add(rep(e, min(5, n - i)));
  }
  return out.join('\n');
}

/// Random self-avoiding path from [start] to [goal] on a grid (DFS).
List<int> randomPath(G g, int rows, int cols, int start, int goal, {int minLen = 0}) {
  for (var attempt = 0; attempt < 200; attempt++) {
    final path = <int>[start];
    final seen = <int>{start};
    bool dfs(int c) {
      if (c == goal) return path.length >= minLen || attempt > 150;
      final r = c ~/ cols, col = c % cols;
      final nbrs = g.shuffled([
        if (r > 0) c - cols,
        if (r < rows - 1) c + cols,
        if (col > 0) c - 1,
        if (col < cols - 1) c + 1,
      ]);
      for (final n in nbrs) {
        if (seen.contains(n)) continue;
        seen.add(n);
        path.add(n);
        if (dfs(n)) return true;
        path.removeLast();
      }
      return false;
    }

    if (dfs(start)) return path;
  }
  // Fallback: L-shaped path.
  final out = <int>[start];
  var c = start;
  while (c % cols != goal % cols) {
    c += c % cols < goal % cols ? 1 : -1;
    out.add(c);
  }
  while (c != goal) {
    c += c < goal ? cols : -cols;
    out.add(c);
  }
  return out;
}

/// Latin square n×n (also a valid 2×2-box sudoku for n = 4).
List<List<int>> latinSquare(G g, int n) {
  final base = n == 4
      ? [
          [0, 1, 2, 3],
          [2, 3, 0, 1],
          [1, 0, 3, 2],
          [3, 2, 1, 0],
        ]
      : [
          for (var r = 0; r < n; r++) [for (var c = 0; c < n; c++) (r + c) % n],
        ];
  final perm = g.shuffled(List.generate(n, (i) => i));
  var rows = base.map((row) => row.map((v) => perm[v]).toList()).toList();
  if (n == 3) rows = g.shuffled(rows);
  return rows;
}

/// Points on simple outlines for dot-to-dot games, in 0..1 space.
List<(double, double)> shapePoints(String shape, int n) {
  final pts = <(double, double)>[];
  switch (shape) {
    case 'house':
      const p = [(0.2, 0.9), (0.2, 0.45), (0.5, 0.12), (0.8, 0.45), (0.8, 0.9), (0.5, 0.9), (0.35, 0.9)];
      return p.take(n).toList();
    case 'boat':
      const p = [
        (0.1, 0.65), (0.25, 0.85), (0.75, 0.85), (0.9, 0.65), (0.55, 0.65),
        (0.55, 0.1), (0.85, 0.5), (0.55, 0.5), (0.45, 0.65), (0.3, 0.65),
      ];
      return p.take(n).toList();
    case 'star':
      for (var i = 0; i < 10; i++) {
        final a = -pi / 2 + i * pi / 5;
        final rr = i.isEven ? 0.45 : 0.2;
        pts.add((0.5 + rr * cos(a), 0.52 + rr * sin(a)));
      }
      return pts.take(n).toList();
    case 'heart':
      for (var i = 0; i < n; i++) {
        final t = 2 * pi * i / n;
        final x = 16 * pow(sin(t), 3);
        final y = 13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t);
        pts.add((0.5 + x / 38, 0.45 - y / 36));
      }
      return pts;
    case 'fish':
    default:
      for (var i = 0; i < n; i++) {
        final t = 2 * pi * i / n;
        // body ellipse with a tail notch
        var x = 0.45 + 0.33 * cos(t);
        var y = 0.5 + 0.25 * sin(t);
        if (cos(t) < -0.85) {
          x = 0.08;
          y = 0.5 + (sin(t) > 0 ? 0.2 : -0.2);
        }
        pts.add((x, y));
      }
      return pts;
  }
}
