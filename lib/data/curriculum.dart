import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/game.dart';

/// Lesson plan read from data/120_logic_language_games_3_6yo_v2.json.
///
/// The JSON is the source of truth for names, descriptions and examples
/// (titles, levels, chapters). The questions themselves are generated in
/// Dart (lib/data/levels/), one generator per game code, so every play is
/// different. If the file cannot be read the app falls back to the short
/// names written in Dart.
class Curriculum {
  Curriculum._({
    required this.title,
    required this.targetAge,
    required this.description,
    required this.chapters,
    required this.levels,
    required this.games,
  });

  static const assetPath = 'data/120_logic_language_games_3_6yo_v2.json';

  /// Loaded at startup by main(); null in tests that do not load it.
  static Curriculum? current;

  final String title;
  final String targetAge;
  final String description;

  /// Keyed by chapter name, e.g. 'Mắt tinh tường'.
  final Map<String, ChapterInfo> chapters;

  /// Keyed by level number (1–12).
  final Map<int, LevelInfo> levels;

  /// Keyed by game code, e.g. 'L1_G01'.
  final Map<String, GameInfo> games;

  static Future<Curriculum> load([AssetBundle? bundle]) async {
    final raw = await (bundle ?? rootBundle).loadString(assetPath);
    return Curriculum.parse(raw);
  }

  factory Curriculum.parse(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final meta = j['metadata'] as Map<String, dynamic>? ?? const {};
    final chapters = <String, ChapterInfo>{};
    for (final c in (meta['chapters'] as List? ?? const [])) {
      final m = c as Map<String, dynamic>;
      final info = ChapterInfo(icon: _s(m['icon']), name: _s(m['name']), focus: _s(m['focus']));
      chapters[info.name] = info;
    }
    final levels = <int, LevelInfo>{};
    final games = <String, GameInfo>{};
    for (final l in (j['levels'] as List? ?? const [])) {
      final m = l as Map<String, dynamic>;
      final n = m['level'] as int;
      final gameCodes = <String>[];
      for (final g in (m['games'] as List? ?? const [])) {
        final gm = g as Map<String, dynamic>;
        final chapter = _s(gm['chapter']);
        final space = chapter.indexOf(' ');
        final info = GameInfo(
          id: gm['id'] as int? ?? 0,
          code: _s(gm['code']),
          level: n,
          title: _s(gm['title']),
          mechanic: _s(gm['mechanic']),
          example: _s(gm['example']),
          chapterIcon: space > 0 ? chapter.substring(0, space) : chapter,
          chapterName: space > 0 ? chapter.substring(space + 1) : chapter,
          uiElements: [for (final e in (gm['ui_elements'] as List? ?? const [])) '$e'],
        );
        games[info.code] = info;
        gameCodes.add(info.code);
      }
      levels[n] = LevelInfo(
        level: n,
        name: _s(m['name']),
        skill: _s(m['target_skill']),
        mathScope: _s(m['math_scope']),
        gameCodes: gameCodes,
      );
    }
    return Curriculum._(
      title: _s(meta['title']),
      targetAge: _s(meta['target_age']),
      description: _s(meta['description']),
      chapters: chapters,
      levels: levels,
      games: games,
    );
  }

  static String _s(Object? v) => v == null ? '' : '$v'.trim();
}

class ChapterInfo {
  const ChapterInfo({required this.icon, required this.name, required this.focus});
  final String icon;
  final String name;
  final String focus;
}

class LevelInfo {
  const LevelInfo({
    required this.level,
    required this.name,
    required this.skill,
    required this.mathScope,
    required this.gameCodes,
  });

  final int level;

  /// Full name, e.g. 'Nhận diện Trực quan Cơ bản (Chưa biết chữ, chưa biết số)'.
  final String name;
  final String skill;
  final String mathScope;
  final List<String> gameCodes;

  /// Name without the trailing note in brackets.
  String get shortName {
    final i = name.indexOf(' (');
    return i > 0 && name.endsWith(')') ? name.substring(0, i) : name;
  }

  /// Text in the trailing brackets, or ''.
  String get note {
    final i = name.indexOf(' (');
    return i > 0 && name.endsWith(')') ? name.substring(i + 2, name.length - 1) : '';
  }
}

class GameInfo {
  const GameInfo({
    required this.id,
    required this.code,
    required this.level,
    required this.title,
    required this.mechanic,
    required this.example,
    required this.chapterIcon,
    required this.chapterName,
    required this.uiElements,
  });

  final int id;
  final String code;
  final int level;
  final String title;
  final String mechanic;
  final String example;
  final String chapterIcon;
  final String chapterName;
  final List<String> uiElements;
}

extension GameDefInfo on GameDef {
  GameInfo? get info => Curriculum.current?.games[code];

  /// Full title from the JSON (falls back to the short Dart title).
  String get fullTitle => info?.title ?? title;

  /// How to play, from the JSON "mechanic".
  String get mechanic => info?.mechanic ?? how;

  /// Example from the JSON, if any.
  String? get example {
    final e = info?.example;
    return e == null || e.isEmpty ? null : e;
  }
}

extension LevelDefInfo on LevelDef {
  LevelInfo? get info => Curriculum.current?.levels[level];

  String get displayName => info?.shortName ?? name;
  String get displayNote => info?.note ?? '';
  String get displaySkill => info?.skill ?? skill;
  String get mathScope => info?.mathScope ?? '';
}

extension ChapterDefInfo on ChapterDef {
  /// What the chapter trains, from the JSON metadata.
  String get focus => Curriculum.current?.chapters[name]?.focus ?? '';
}
