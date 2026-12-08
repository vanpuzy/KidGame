import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kid/data/ages.dart';
import 'package:game_kid/data/maze.dart';
import 'package:game_kid/models/game.dart';
import 'package:game_kid/models/question.dart';
import 'package:game_kid/widgets/questions/base.dart';

G _g(int seed, [AgeBand? age]) => G(Random(seed), Lang.vi, age);

bool _adjacent(int a, int b, int cols) => (a ~/ cols - b ~/ cols).abs() + (a % cols - b % cols).abs() == 1;

void main() {
  test('corridor mazes 3×3 to 8×8 always reach the goal, the long way round', () {
    for (var n = 3; n <= 8; n++) {
      for (var seed = 0; seed < 150; seed++) {
        final q = corridorMaze(_g(seed), n, n) as PathQuestion;
        final open = {for (var i = 0; i < n * n; i++) if (q.cells[i] != q.wall) i};
        final dist = mazeDistances(n, n, open, q.start);
        expect(dist[q.goal], isNotNull, reason: '$n×$n seed $seed');
        expect(dist[q.goal], greaterThanOrEqualTo(n - 1), reason: '$n×$n seed $seed');
        expect(q.start, isNot(q.goal));
        // Real walls, not an open field.
        if (n >= 4) expect(open.length, lessThan(n * n), reason: '$n×$n seed $seed');
      }
    }
  });

  test('several friends: a solution exists with no shared squares, walls or crossings', () {
    for (final (n, k) in [(4, 2), (5, 2), (6, 2), (6, 3), (7, 3), (8, 3)]) {
      for (var seed = 0; seed < 150; seed++) {
        final q = multiMaze(_g(seed), n, k) as MultiPathQuestion;
        expect(q.pairs.length, k);
        final ends = {for (final p in q.pairs) ...[p.$1, p.$2]};
        expect(ends.length, 2 * k, reason: 'distinct starts and goals');
        final used = <int>{};
        for (var i = 0; i < k; i++) {
          final s = q.solution[i];
          expect(s.first, q.pairs[i].$1);
          expect(s.last, q.pairs[i].$2);
          for (var j = 1; j < s.length; j++) {
            expect(_adjacent(s[j - 1], s[j], n), isTrue, reason: '$n k$k seed $seed');
          }
          for (final c in s) {
            expect(q.walls.contains(c), isFalse);
            expect(used.add(c), isTrue, reason: 'paths must not share squares');
          }
        }
        expect(q.pairs.map((p) => p.$3).toSet().length, k, reason: 'different friends');
      }
    }
  });

  test('the practice mix grows with age', () {
    int biggest(AgeBand a) {
      var m = 0;
      for (var s = 0; s < 200; s++) {
        final q = mazeFor(_g(s, a), minSize: 3, maxSize: 8);
        m = max(m, q is PathQuestion ? q.rows : (q as MultiPathQuestion).rows);
      }
      return m;
    }

    expect(biggest(AgeBand.all.first), lessThan(biggest(AgeBand.all.last)));
  });

  Future<void> pumpQ(WidgetTester tester, Question q, GlobalKey<QuestionViewState> key, List<bool> ready) async {
    tester.view.physicalSize = const Size(420, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(width: 400, child: buildQuestionView(q, key: key, locked: false, onReady: ready.add)),
      ),
    ));
  }

  /// Centre of a square of the grid, on screen.
  Offset centre(WidgetTester tester, int c, int cols) {
    final box = tester.getRect(find.byKey(const ValueKey('mazeGrid')));
    final cell = (box.width - 14) / cols - 2;
    return box.topLeft + Offset(7 + (c % cols) * (cell + 2) + cell / 2, 7 + (c ~/ cols) * (cell + 2) + cell / 2);
  }

  testWidgets('dragging each friend along its way finishes; crossing is refused', (tester) async {
    final q = multiMaze(_g(3), 5, 2) as MultiPathQuestion;
    final key = GlobalKey<QuestionViewState>();
    final ready = <bool>[];
    await pumpQ(tester, q, key, ready);

    // Friend 1 tries to walk onto friend 2's start: refused.
    final s0 = q.solution[0];
    final other = q.pairs[1].$1;
    final g = await tester.startGesture(centre(tester, s0.first, 5));
    await g.moveTo(centre(tester, other, 5));
    await g.up();
    await tester.pump();
    expect(key.currentState!.complete, isFalse);

    for (final s in q.solution) {
      final d = await tester.startGesture(centre(tester, s.first, 5));
      for (final c in s.skip(1)) {
        await d.moveTo(centre(tester, c, 5));
        await tester.pump();
      }
      await d.up();
      await tester.pump();
    }
    expect(key.currentState!.complete, isTrue);
    expect(ready.last, isTrue);
    expect(key.currentState!.evaluate(), isTrue);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a corridor maze can be solved by dragging', (tester) async {
    final q = corridorMaze(_g(5), 6, 6) as PathQuestion;
    final open = {for (var i = 0; i < 36; i++) if (q.cells[i] != q.wall) i};
    // Walk back from the goal along shrinking distances.
    final dist = mazeDistances(6, 6, open, q.start);
    final way = [q.goal];
    while (way.last != q.start) {
      way.add(open.firstWhere((c) => _adjacent(c, way.last, 6) && dist[c] == dist[way.last]! - 1));
    }
    final key = GlobalKey<QuestionViewState>();
    final ready = <bool>[];
    await pumpQ(tester, q, key, ready);
    final d = await tester.startGesture(centre(tester, q.start, 6));
    for (final c in way.reversed.skip(1)) {
      await d.moveTo(centre(tester, c, 6));
      await tester.pump();
    }
    await d.up();
    await tester.pump();
    expect(ready.last, isTrue);
    expect(key.currentState!.evaluate(), isTrue);
    await tester.pump(const Duration(seconds: 1));
  });
}
