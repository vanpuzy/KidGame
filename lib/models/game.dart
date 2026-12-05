import 'dart:math';

import 'package:flutter/material.dart';

import '../data/ages.dart';
import '../data/content_pack.dart';
import 'question.dart';

enum Lang { vi, en }

/// Generation context: randomness + chosen content language.
class G {
  G(this.r, this.lang, [this.age, this.liked = const {}, this.childName]);
  final Random r;
  final Lang lang;

  /// The child's age group, when known: picks book questions of the right
  /// difficulty.
  final AgeBand? age;

  /// Pictures (emoji) to show more often, from what the parent said the
  /// child likes (data/profile.dart).
  final Set<String> liked;

  /// The child's name, used in story questions; null if not given.
  final String? childName;

  bool get en => lang == Lang.en;
  String t(String vi, String en) => this.en ? en : vi;

  bool get _personal => liked.isNotEmpty || (childName?.isNotEmpty ?? false);

  bool _likes(Object? e) {
    if (e == null || e is num) return false;
    if (e is String && e == childName) return true;
    final s = e.toString();
    for (final l in liked) {
      if (s.contains(l)) return true;
    }
    return false;
  }

  /// Random element; about half the time one the child likes, if any.
  T pick<T>(List<T> l) {
    if (_personal && l.length > 1 && chance(0.5)) {
      final fav = l.where(_likes).toList();
      if (fav.isNotEmpty) return fav[r.nextInt(fav.length)];
    }
    return l[r.nextInt(l.length)];
  }

  /// [n] distinct random elements, in random order; about half the time the
  /// ones the child likes are taken first.
  List<T> sample<T>(Iterable<T> l, int n) {
    final all = List<T>.of(l)..shuffle(r);
    if (_personal && n < all.length && chance(0.5)) {
      final fav = all.where(_likes).toList();
      if (fav.isNotEmpty) {
        all
          ..removeWhere(_likes)
          ..insertAll(0, fav);
        return (all.take(n).toList())..shuffle(r);
      }
    }
    return all.take(n).toList();
  }

  List<T> shuffled<T>(Iterable<T> l) => List<T>.of(l)..shuffle(r);

  /// Inclusive range.
  int range(int a, int b) => a + r.nextInt(b - a + 1);
  bool chance(double p) => r.nextDouble() < p;
}

typedef GameMaker = Question Function(G g);

class ChapterDef {
  const ChapterDef(this.icon, this.name);
  final String icon;
  final String name;
}

const chapterObserve = ChapterDef('🦊', 'Mắt tinh tường');
const chapterPattern = ChapterDef('🐼', 'Tìm quy luật');
const chapterNumbers = ChapterDef('🐨', 'Đếm và so sánh');
const chapterWords = ChapterDef('🐰', 'Bé học từ');
const chapterSentences = ChapterDef('🐧', 'Từ và câu');
const chapterLogic = ChapterDef('🐯', 'Tư duy logic');
const chapterWorld = ChapterDef('🦉', 'Thế giới quanh bé');

const allChapters = [
  chapterObserve,
  chapterPattern,
  chapterNumbers,
  chapterWords,
  chapterSentences,
  chapterLogic,
  chapterWorld,
];

/// One game (one node on the path).
class GameDef {
  const GameDef({
    required this.code,
    required this.title,
    required this.chapter,
    required this.how,
    required this.make,
    this.lesson,
    this.count = 5,
  });

  final String code;
  final String title;
  final ChapterDef chapter;

  /// Short "cách chơi" shown before starting.
  final String how;
  final GameMaker make;

  /// Custom full lesson (multi-step games); overrides [make].
  final List<Question> Function(G g)? lesson;
  final int count;
}

class LevelDef {
  const LevelDef({
    required this.level,
    required this.name,
    required this.skill,
    required this.color,
    required this.shadow,
    required this.games,
  });

  final int level;
  final String name;
  final String skill;
  final Color color;
  final Color shadow;
  final List<GameDef> games;

  String get id => 'L$level';
}

List<Question> buildGameLesson(GameDef game, G g) {
  List<Question> generated(int n) =>
      game.lesson != null ? game.lesson!(g).take(n).toList() : uniqueQuestions([game.make], g, n);
  // Hand-written questions from data/content/questions/<code>.json.
  final custom = customLesson(game, g, generated);
  if (custom != null) return custom;
  if (game.lesson != null) return game.lesson!(g);
  return uniqueQuestions([game.make], g, game.count);
}

/// Mixed lesson from several games (practice).
List<Question> buildMixedLesson(List<GameDef> games, G g, {int count = 8}) =>
    uniqueQuestions([for (final x in games) customMaker(x)], g, count);

/// [count] questions from [makers], avoiding repeats when possible.
List<Question> uniqueQuestions(List<GameMaker> makers, G g, int count) {
  final out = <Question>[];
  final seen = <String>{};
  var cycle = <GameMaker>[];
  var attempts = 0;
  while (out.length < count && attempts < count * 40) {
    attempts++;
    if (cycle.isEmpty) cycle = g.shuffled(makers);
    final q = cycle.removeLast()(g);
    if (seen.add(q.key) || attempts > count * 30) out.add(q);
  }
  return out;
}
