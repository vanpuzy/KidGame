import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game_kid/data/levels.dart';
import 'package:game_kid/models/game.dart';
import 'package:game_kid/models/question.dart';
import 'package:game_kid/services/audio.dart';

/// Can the walker reach the goal following the path rule?
bool _pathSolvable(PathQuestion q) {
  final period = q.rule == PathRule.sequence ? q.sequence.length : 1;
  final seen = <(int, int)>{(q.start, 0)};
  final queue = [(q.start, 0)];
  while (queue.isNotEmpty) {
    final (cell, step) = queue.removeLast();
    final r = cell ~/ q.cols, c = cell % q.cols;
    for (final (dr, dc) in const [(0, 1), (1, 0), (0, -1), (-1, 0)]) {
      final nr = r + dr, nc = c + dc;
      if (nr < 0 || nc < 0 || nr >= q.rows || nc >= q.cols) continue;
      final n = nr * q.cols + nc;
      final nextStep = step + 1;
      if (!q.allowed(n, nextStep)) continue;
      if (n == q.goal) return true;
      final st = (n, nextStep % period);
      if (seen.add(st)) queue.add(st);
    }
  }
  return false;
}

/// Backtracking check that a latin-square puzzle has a solution.
bool _gridSolvable(GridFillQuestion q) {
  final g = List<String?>.of(q.given);
  bool ok(int i, String s) {
    final r = i ~/ q.n, c = i % q.n;
    for (var k = 0; k < q.n; k++) {
      if (g[r * q.n + k] == s || g[k * q.n + c] == s) return false;
    }
    return true;
  }

  bool solve(int i) {
    if (i == g.length) return true;
    if (g[i] != null) return solve(i + 1);
    for (final s in q.symbols) {
      if (ok(i, s)) {
        g[i] = s;
        if (solve(i + 1)) return true;
        g[i] = null;
      }
    }
    return false;
  }

  return solve(0);
}

void _validate(Question q, String where) {
  final why = '$where ${q.key}';
  expect(q.prompt.trim(), isNotEmpty, reason: why);
  switch (q) {
    case ChoiceQuestion():
      expect(q.options.toSet().length, q.options.length, reason: 'duplicate options $why');
      expect(q.options.length, greaterThanOrEqualTo(2), reason: why);
      expect(q.answer, inInclusiveRange(0, q.options.length - 1), reason: why);
    case FillBlankQuestion():
      expect(q.options.toSet().length, q.options.length, reason: 'duplicate options $why');
      expect(q.answer, inInclusiveRange(0, q.options.length - 1), reason: why);
    case ArrangeQuestion():
      expect(q.answer.length, greaterThanOrEqualTo(2), reason: why);
    case MatchQuestion():
      expect(q.pairs.length, greaterThanOrEqualTo(3), reason: why);
      expect(q.pairs.map((p) => p.$1).toSet().length, q.pairs.length, reason: why);
      expect(q.pairs.map((p) => p.$2).toSet().length, q.pairs.length, reason: why);
    case SortQuestion():
      expect(q.groups.length, inInclusiveRange(2, 3), reason: why);
      expect(q.items.length, q.groups.length, reason: why);
      final all = <String>{};
      for (final it in q.items) {
        expect(it, isNotEmpty, reason: why);
        for (final x in it) {
          expect(all.add(x), isTrue, reason: 'item "$x" in two groups $why');
        }
      }
    case SelectQuestion():
      expect(q.cells, isNotEmpty, reason: why);
      expect(q.targets, isNotEmpty, reason: why);
      expect(q.targets.every((t) => t >= 0 && t < q.cells.length), isTrue, reason: why);
    case TapOrderQuestion():
      expect(q.points.length, q.labels.length, reason: why);
      expect(q.labels.length, greaterThanOrEqualTo(3), reason: why);
    case PathQuestion():
      expect(q.cells.length, q.rows * q.cols, reason: why);
      expect(q.start != q.goal, isTrue, reason: why);
      expect(_pathSolvable(q), isTrue, reason: 'unsolvable path $why');
    case MultiPathQuestion():
      expect(q.pairs.length, greaterThanOrEqualTo(2), reason: why);
      expect(q.solution.length, q.pairs.length, reason: why);
      final used = <int>{};
      for (var i = 0; i < q.pairs.length; i++) {
        expect(q.solution[i].first, q.pairs[i].$1, reason: why);
        expect(q.solution[i].last, q.pairs[i].$2, reason: why);
        for (final c in q.solution[i]) {
          expect(q.walls.contains(c), isFalse, reason: why);
          expect(used.add(c), isTrue, reason: 'paths share a square $why');
        }
      }
    case GridFillQuestion():
      expect(q.given.length, q.n * q.n, reason: why);
      expect(q.symbols.length, q.n, reason: why);
      expect(q.given.any((x) => x == null), isTrue, reason: why);
      expect(_gridSolvable(q), isTrue, reason: 'unsolvable grid $why');
    case MemoryQuestion():
      expect(q.pairs.length, greaterThanOrEqualTo(2), reason: why);
    case CounterQuestion():
      expect(q.plates, isNotEmpty, reason: why);
      for (final p in q.plates) {
        expect(p.target, greaterThanOrEqualTo(0), reason: why);
        if (!p.editable) expect(p.start, p.target, reason: why);
      }
      expect(q.plates.any((p) => p.editable && p.start != p.target), isTrue, reason: 'already solved $why');
      if (q.pool != null) {
        final need = q.plates.fold<int>(0, (a, p) => a + p.target);
        expect(need, lessThanOrEqualTo(q.pool!), reason: why);
      }
  }
}

void main() {
  test('14 levels of at least 10 games with unique codes', () {
    expect(allLevels.length, 14);
    for (final l in allLevels) {
      expect(l.games.length, greaterThanOrEqualTo(10), reason: l.id);
      for (var i = 0; i < l.games.length; i++) {
        expect(l.games[i].code, '${l.id}_G${(i + 1).toString().padLeft(2, '0')}', reason: 'mã trò theo thứ tự');
      }
    }
    final codes = allGames.map((g) => g.code).toSet();
    expect(codes.length, allGames.length);
    expect(codes.contains('L1_G01') && codes.contains('L12_G10'), isTrue);
  });

  for (final lang in Lang.values) {
    test('every game builds valid questions ($lang)', () {
      for (var seed = 0; seed < 25; seed++) {
        for (final game in allGames) {
          final qs = buildGameLesson(game, G(Random(seed * 7919 + game.code.hashCode), lang));
          expect(qs, isNotEmpty, reason: game.code);
          for (final q in qs) {
            _validate(q, '${game.code}/$lang/s$seed');
          }
        }
      }
    });
  }

  test('speech text has no raw symbols', () {
    for (final lang in Lang.values) {
      for (final game in allGames) {
        for (final q in buildGameLesson(game, G(Random(1), lang))) {
          final s = normalizeSpeech(questionSpeech(q), lang);
          expect(s.contains('❓'), isFalse, reason: '${game.code}: $s');
        }
      }
    }
  });
}
