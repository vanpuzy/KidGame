import 'dart:math';

import 'package:flutter/material.dart';

import '../data/ages.dart';
import '../data/content_pack.dart';
import 'question.dart';

enum Lang { vi, en }

/// Generation context: randomness + chosen content language.
class G {
  G(this.r, this.lang, [this.age]);
  final Random r;
  final Lang lang;

  /// The child's age group, when known: picks book questions of the right
  /// difficulty.
  final AgeBand? age;

  bool get en => lang == Lang.en;
  String t(String vi, String en) => this.en ? en : vi;

  T pick<T>(List<T> l) => l[r.nextInt(l.length)];
  List<T> sample<T>(Iterable<T> l, int n) => (List<T>.of(l)..shuffle(r)).take(n).toList();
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
