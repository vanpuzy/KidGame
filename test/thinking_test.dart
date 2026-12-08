import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game_kid/activities/thinking.dart';
import 'package:game_kid/data/ages.dart';
import 'package:game_kid/models/game.dart';
import 'package:game_kid/models/question.dart';

void main() {
  test('thinking puzzles: valid at every age, matrices solve uniquely', () {
    for (final age in AgeBand.all) {
      for (var seed = 0; seed < 200; seed++) {
        final g = G(Random(seed), Lang.vi, age);
        for (final make in [matrix3, analogy, clockSequence, walker]) {
          final q = make(g) as ChoiceQuestion;
          expect(q.options.toSet().length, q.options.length, reason: '${q.prompt} ${q.options}');
          expect(q.options.length, greaterThanOrEqualTo(3), reason: '${q.prompt} ${q.options}');
        }
        // Matrix: the answer is the only option that keeps its row and column free of repeats.
        final m = matrix3(g) as ChoiceQuestion;
        final rows = m.stimulus!.substring(4).split(';').map((r) => r.split(',')).toList();
        final r = rows.indexWhere((x) => x.contains('❓'));
        final c = rows[r].indexOf('❓');
        bool fits(String o) {
          final row = [...rows[r]]..[c] = o;
          final col = [for (final x in rows) x[c]]..[r] = o;
          return row.toSet().length == 3 && col.toSet().length == 3;
        }
        // Easy: the only one that fits. Hard (two things change): the answer fits too.
        final fitting = [for (final o in m.options) if (fits(o)) o];
        if (age.id < 2) {
          expect(fitting, [m.options[m.answer]], reason: m.stimulus);
        } else {
          expect(fitting, contains(m.options[m.answer]), reason: m.stimulus);
        }

        final s = oddInCrowd(g) as SelectQuestion;
        final k = s.targets.single;
        expect(s.cells.where((x) => x == s.cells[k]).length, 1);
      }
      expect(thinkingLesson(Random(3), age: age).length, 10);
    }
  });
}
