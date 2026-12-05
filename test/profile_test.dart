import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game_kid/data/content.dart';
import 'package:game_kid/data/kinds.dart';
import 'package:game_kid/data/levels.dart';
import 'package:game_kid/data/profile.dart';
import 'package:game_kid/models/game.dart';

void main() {
  test('interests make their pictures more frequent', () {
    final liked = likedFor({'vehicles'});
    final vehicles = cats.firstWhere((c) => c.en == 'vehicles');
    var plain = 0, fav = 0;
    for (var i = 0; i < 2000; i++) {
      if (G(Random(i), Lang.vi).pick(cats) == vehicles) plain++;
      if (G(Random(i), Lang.vi, null, liked).pick(cats) == vehicles) fav++;
    }
    expect(fav, greaterThan(plain * 3));
  });

  test('sample still returns distinct items, in any order', () {
    final g = G(Random(1), Lang.vi, null, likedFor({'animals'}));
    for (var i = 0; i < 200; i++) {
      final s = g.sample(['🚗', '🐶', '🍎', '🐱', '🌸', '🚌'], 4);
      expect(s.toSet().length, 4);
    }
  });

  test("the child's name appears in story questions", () {
    final g = G(Random(3), Lang.vi, null, const {}, 'Su');
    expect(names(g).first, 'Su');
    expect(names(g).length, 10);
    var seen = 0;
    for (var i = 0; i < 100; i++) {
      if (G(Random(i), Lang.vi, null, const {}, 'Su').sample(names(g), 3).contains('Su')) seen++;
    }
    expect(seen, greaterThan(40));
  });

  test('every game still builds with a full profile', () {
    final liked = likedFor([for (final i in Interest.all) i.id]);
    for (final lang in Lang.values) {
      for (final level in allLevels) {
        for (final game in level.games) {
          for (var seed = 0; seed < 10; seed++) {
            expect(buildGameLesson(game, G(Random(seed), lang, null, liked, 'Bông')), isNotEmpty,
                reason: game.code);
          }
        }
      }
    }
  });

  test('every skill and interest points at real data', () {
    final kindIds = {for (final k in allKinds) k.id};
    for (final s in SkillFocus.all) {
      for (final k in s.kinds) {
        expect(kindIds, contains(k), reason: s.id);
      }
    }
    for (final i in Interest.all) {
      for (final e in i.emoji) {
        expect(emojiNames.containsKey(e), isTrue, reason: '${i.id} $e has no name');
      }
    }
  });
}
