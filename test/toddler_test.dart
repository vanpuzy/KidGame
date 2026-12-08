import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game_kid/activities/toddler.dart';
import 'package:game_kid/data/ages.dart';
import 'package:game_kid/models/game.dart';
import 'package:game_kid/models/question.dart';

void main() {
  test('toddler lessons: 8 valid questions, the new kinds right', () {
    for (var seed = 0; seed < 200; seed++) {
      final qs = toddlerLesson(Random(seed));
      expect(qs.length, 8);
      expect(qs.map((q) => q.key).toSet().length, 8, reason: 'no repeats');
    }
    for (var seed = 0; seed < 300; seed++) {
      final g = G(Random(seed), Lang.vi, AgeBand.all.first);
      for (final make in [moreOrLess, countToThree, feelings, tower]) {
        final q = make(g) as ChoiceQuestion;
        expect(q.options.toSet().length, q.options.length, reason: q.prompt);
        expect(q.options.length, inInclusiveRange(2, 3), reason: q.prompt);
        expect(q.answer, inInclusiveRange(0, q.options.length - 1));
      }
      final m = moreOrLess(g) as ChoiceQuestion;
      final counts = [for (final o in m.options) o.runes.length];
      final right = counts[m.answer];
      expect(m.prompt.contains('NHIỀU') ? right == counts.reduce(max) : right == counts.reduce(min), isTrue);
      expect((counts[0] - counts[1]).abs(), greaterThanOrEqualTo(3), reason: 'clear difference, no counting needed');
      final c = countToThree(g) as ChoiceQuestion;
      expect(c.stimulus!.split(' ').length, int.parse(c.options[c.answer]));
    }
  });
}
