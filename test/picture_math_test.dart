import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game_kid/activities/picture_math.dart';
import 'package:game_kid/data/ages.dart';
import 'package:game_kid/models/game.dart';
import 'package:game_kid/models/question.dart';

int _count(String s, String e) => e.allMatches(s).length;

void main() {
  test('picture sums: right answers, in range, no repeated options', () {
    for (final (_, max) in pictureMathLevels) {
      for (var seed = 0; seed < 300; seed++) {
        final g = G(Random(seed), Lang.vi, AgeBand.all.first);
        for (final make in [addPictures, takeAway, whichSum, whichPicture, missingGroup, moreSide, compareSign, compareSum]) {
          final q = make(g, max);
          if (q is! ChoiceQuestion) continue;
          expect(q.options.toSet().length, q.options.length, reason: '${q.prompt} ${q.options}');
          expect(q.options.length, greaterThanOrEqualTo(3), reason: q.prompt);
          expect(q.answer, inInclusiveRange(0, q.options.length - 1));
        }
        final a = addPictures(g, max) as ChoiceQuestion;
        final s = int.parse(a.options[a.answer]);
        expect(s, lessThanOrEqualTo(max));
        final parts = a.stimulus!.split('➕');
        final e = String.fromCharCodes(parts[0].trim().runes.take(1));
        expect(_count(parts[0], e) + _count(parts[1], e), s, reason: a.stimulus);

        final t = takeAway(g, max) as ChoiceQuestion;
        final tp = t.stimulus!.split('➖');
        final te = String.fromCharCodes(tp[0].trim().runes.take(1));
        expect(_count(tp[0], te) - _count(tp[1], te), int.parse(t.options[t.answer]), reason: t.stimulus);
      }
      final qs = pictureMathLesson(Random(1), max);
      expect(qs.length, 10);
    }
  });
}
