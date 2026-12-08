import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game_kid/activities/observe.dart';
import 'package:game_kid/data/ages.dart';
import 'package:game_kid/models/game.dart';
import 'package:game_kid/models/question.dart';

void main() {
  test('observe & senses: answers are right and options distinct', () {
    for (final age in AgeBand.all) {
      for (var seed = 0; seed < 200; seed++) {
        final g = G(Random(seed), Lang.vi, age);
        for (final make in [leftRight, sameTurn, decode, copyDots, sameQuad, senses, dayNight]) {
          final q = make(g);
          if (q is ChoiceQuestion) {
            expect(q.options.toSet().length, q.options.length, reason: '${q.prompt} ${q.options}');
            expect(q.options.length, greaterThanOrEqualTo(3), reason: q.prompt);
          }
        }
        // Left / right: the row is the first line of the table.
        final lr = leftRight(g) as ChoiceQuestion;
        final row = lr.stimulus!.substring(4).split(';').first.split(',');
        final ans = lr.options[lr.answer];
        final i = row.indexOf(ans);
        final p = lr.prompt;
        final m = RegExp(r'của (.+) là').firstMatch(p) ?? RegExp(r'Đi từ (.+), bước').firstMatch(p);
        if (p.contains('ngoài cùng')) {
          expect(i, p.contains('trái') ? 0 : row.length - 1, reason: p);
        } else {
          final j = row.indexOf(m!.group(1)!);
          final steps = p.contains('2 ô') ? 2 : 1;
          expect(i - j, p.contains('trái') ? -steps : steps, reason: '$p $row');
        }
        // Code: decode the pictures back with the table.
        final d = decode(g) as ChoiceQuestion;
        final t = d.stimulus!.substring(4).split(';');
        final syms = t[0].split(','), nums = t[1].split(',');
        final asked = RegExp(r'(dãy|số) (\S+) ').firstMatch(d.prompt)!.group(2)!;
        String toNum(String s) {
          var out = '';
          var rest = s;
          while (rest.isNotEmpty) {
            final k = syms.indexWhere(rest.startsWith);
            out += nums[k];
            rest = rest.substring(syms[k].length);
          }
          return out;
        }

        final a = d.options[d.answer];
        if (d.prompt.contains('là số nào')) {
          expect(a, toNum(asked), reason: d.prompt);
        } else {
          expect(toNum(a), asked, reason: d.prompt);
        }
        // Same quad / dots: exactly one option equals the model (when copying).
        final c = copyDots(g) as ChoiceQuestion;
        if (!c.prompt.contains('soi gương')) {
          expect(c.options.where((o) => o == c.stimulus).length, 1);
          expect(c.options[c.answer], c.stimulus);
        } else {
          expect(c.options[c.answer], isNot(c.stimulus));
        }
        final s = sameWay(g) as SelectQuestion;
        expect(s.targets, {for (var k = 0; k < s.cells.length; k++) if (s.cells[k] == s.stimulus) k});
        final o = sizeOrder(g) as ArrangeQuestion;
        final sizes = [for (final x in o.answer) double.parse(x.split(':')[1])];
        final sorted = [...sizes]..sort();
        expect(sizes, o.prompt.contains('NHỎ đến TO') ? sorted : sorted.reversed.toList());
      }
      expect(observeLesson(Random(2), age: age).length, 10);
    }
    expect(sensesLesson(Random(1)).length, 8);
  });
}
