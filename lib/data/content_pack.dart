import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../models/game.dart';
import 'gen.dart';
import '../models/question.dart';

/// Editable content in data/content/ (see data/content/README.md):
///
/// * `media.json`: for any picture key (an emoji such as 🐄 or your own key
///   such as `bo_sua`), its Vietnamese/English name and an optional image
///   that replaces the emoji everywhere in the app.
/// * `questions/<CODE>.json`: hand-written questions for one game, with
///   pictures or videos. `mode` says how they mix with generated ones.
class ContentPack {
  ContentPack({required this.media, required this.games});

  static const root = 'data/content/';
  static const mediaFile = '${root}media.json';
  static const questionsDir = '${root}questions/';

  /// Question sets made from worksheets (tool/bip/extract.py). Same format
  /// as questions/*.json; several files may target the same game.
  static const packsDir = '${root}packs/';

  /// Loaded at startup by main(); null when the folder is missing.
  static ContentPack? current;

  final Map<String, MediaItem> media;
  final Map<String, GameContent> games;

  /// Reads media.json and every questions/*.json (files starting with `_`
  /// are templates and are skipped). A broken file is reported in [errors]
  /// and skipped, so one typo cannot stop the app.
  static Future<ContentPack> load({AssetBundle? bundle, List<String>? errors}) async {
    final b = bundle ?? rootBundle;
    var media = <String, MediaItem>{};
    try {
      media = parseMedia(await b.loadString(mediaFile));
    } catch (e) {
      errors?.add('$mediaFile: $e');
    }
    final games = <String, GameContent>{};
    final manifest = await AssetManifest.loadFromAssetBundle(b);
    final packs = <GameContent>[];
    for (final path in manifest.listAssets()) {
      final dir = path.startsWith(questionsDir) ? questionsDir : (path.startsWith(packsDir) ? packsDir : null);
      if (dir == null || !path.endsWith('.json')) continue;
      if (path.substring(dir.length).startsWith('_')) continue;
      try {
        final g = GameContent.parse(await b.loadString(path));
        if (dir == packsDir) {
          packs.add(g);
        } else {
          games[g.code] = g;
        }
      } catch (e) {
        errors?.add('$path: $e');
      }
    }
    for (final p in packs) {
      final own = games[p.code];
      games[p.code] = own == null ? p : own.mergedWith(p);
    }
    return ContentPack(media: media, games: games);
  }

  static Map<String, MediaItem> parseMedia(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final items = j['items'] as Map<String, dynamic>? ?? const {};
    return {
      for (final e in items.entries)
        e.key: MediaItem.fromJson(e.key, e.value as Map<String, dynamic>),
    };
  }

  /// Asset path or URL for a path written in the content files.
  static String resolve(String path) =>
      path.startsWith('http://') || path.startsWith('https://') || path.startsWith(root) ? path : '$root$path';

  static bool isUrl(String path) => path.startsWith('http://') || path.startsWith('https://');
}

class MediaItem {
  const MediaItem({required this.key, this.vi, this.en, this.image});

  factory MediaItem.fromJson(String key, Map<String, dynamic> j) {
    String? s(String k) {
      final v = j[k];
      return v is String && v.trim().isNotEmpty ? v.trim() : null;
    }

    return MediaItem(key: key, vi: s('vi'), en: s('en'), image: s('image'));
  }

  final String key;
  final String? vi;
  final String? en;

  /// Path under data/content/ (e.g. images/bo_sua.png) or a URL.
  final String? image;
}

enum ContentMode {
  /// Only questions made by the app (the files are just documentation).
  generated,

  /// Your questions first, then generated ones until the lesson is full.
  mix,

  /// Only your questions.
  custom,
}

/// Hand-written questions for one game.
class GameContent {
  GameContent({required this.code, required this.mode, required this.questions, this.count, this.perLesson});

  factory GameContent.parse(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final code = j['code'];
    if (code is! String || code.isEmpty) throw const FormatException('thiếu "code"');
    final modeName = (j['mode'] as String? ?? 'generated').trim();
    final mode = ContentMode.values.where((m) => m.name == modeName).firstOrNull;
    if (mode == null) {
      throw FormatException('"mode" phải là generated, mix hoặc custom (đang là "$modeName")');
    }
    final list = j['questions'] as List? ?? const [];
    final qs = <CustomQuestion>[];
    for (var i = 0; i < list.length; i++) {
      final m = list[i] as Map<String, dynamic>;
      try {
        final q = CustomQuestion(m);
        q.build(Random(0)); // validate now, not in the middle of a lesson
        qs.add(q);
      } catch (e) {
        throw FormatException('câu hỏi số ${i + 1}: $e');
      }
    }
    return GameContent(
      code: code,
      mode: mode,
      questions: qs,
      count: j['count'] as int?,
      perLesson: j['per_lesson'] as int?,
    );
  }

  /// Your file (this) plus a pack: questions are pooled. Your "mode" wins
  /// unless it is "generated", in which case the pack's mode is used.
  GameContent mergedWith(GameContent pack) => GameContent(
        code: code,
        mode: mode == ContentMode.generated ? pack.mode : mode,
        questions: [...questions, ...pack.questions],
        count: count ?? pack.count,
        perLesson: perLesson ?? pack.perLesson,
      );

  final String code;
  final ContentMode mode;
  final List<CustomQuestion> questions;

  /// Questions per lesson (defaults to the game's own count).
  final int? count;

  /// In "mix" mode: at most this many of your questions per lesson, the
  /// rest generated (default: as many as fit).
  final int? perLesson;

  List<CustomQuestion> forLang(Lang lang) => [for (final q in questions) if (q.langs.contains(lang)) q];
}

/// One question as written in JSON. Built into a [Question] each time it
/// is played, so options can be shuffled.
class CustomQuestion {
  CustomQuestion(this.json)
      : langs = switch ((json['lang'] as String? ?? 'vi').trim()) {
          'en' => {Lang.en},
          'all' => {Lang.vi, Lang.en},
          _ => {Lang.vi},
        };

  final Map<String, dynamic> json;
  final Set<Lang> langs;

  /// "do_kho": 1 easy, 2 medium, 3 hard (see AgeBand); null = any age.
  int? get difficulty => json['do_kho'] as int?;

  /// "loai": the kind of question (QuestionKind id); null = the game's kind.
  String? get kind => json['loai'] as String?;

  String get type => (json['type'] as String? ?? 'choice').trim();

  Question build(Random r) {
    final j = json;
    String req(String k) {
      final v = j[k];
      if (v is! String || v.trim().isEmpty) throw FormatException('thiếu "$k"');
      return v;
    }

    String? opt(String k) {
      final v = j[k];
      return v is String && v.trim().isNotEmpty ? v : null;
    }

    List<String> strings(String k, {int min = 1}) {
      final v = j[k];
      if (v is! List || v.length < min) throw FormatException('"$k" cần ít nhất $min mục');
      return [for (final x in v) '$x'];
    }

    final prompt = req('prompt');
    final explain = opt('explain');
    final speech = opt('speech');
    final video = opt('video');
    final image = opt('image');
    final stimulus = video != null
        ? 'video:${ContentPack.resolve(video)}'
        : image != null
            ? 'img:${ContentPack.resolve(image)}'
            : opt('picture');
    final shuffle = j['shuffle'] as bool? ?? true;

    /// Index of the answer: a number, or the text of the right option.
    int answerIndex(List<String> options) {
      final a = j['answer'];
      final i = a is int ? a : options.indexOf('$a');
      if (i < 0 || i >= options.length) throw FormatException('"answer" ($a) không có trong "options"');
      return i;
    }

    (List<String>, int) shuffled(List<String> options, int answer) {
      if (!shuffle) return (options, answer);
      final order = List.generate(options.length, (i) => i)..shuffle(r);
      return ([for (final i in order) options[i]], order.indexOf(answer));
    }

    switch (type) {
      case 'choice':
        final options = strings('options', min: 2);
        final (o, a) = shuffled(options, answerIndex(options));
        return ChoiceQuestion(
          prompt: prompt,
          explain: explain,
          speech: speech,
          stimulus: stimulus,
          options: o,
          answer: a,
          grid: j['grid'] as bool? ?? o.every((x) => x.runes.length <= 3 || x.startsWith('img:')),
        );
      case 'truefalse':
        final yes = langs.length == 1 && langs.first == Lang.en ? 'True' : 'Đúng';
        final no = langs.length == 1 && langs.first == Lang.en ? 'False' : 'Sai';
        final ans = j['answer'];
        if (ans is! bool) throw const FormatException('"answer" phải là true hoặc false');
        return ChoiceQuestion(
          prompt: prompt,
          explain: explain,
          speech: speech,
          stimulus: stimulus,
          options: [yes, no],
          answer: ans ? 0 : 1,
        );
      case 'fill':
        final options = strings('options', min: 2);
        final (o, a) = shuffled(options, answerIndex(options));
        return FillBlankQuestion(
          prompt: prompt,
          explain: explain,
          speech: speech,
          stimulus: stimulus,
          before: j['before'] as String? ?? '',
          after: j['after'] as String? ?? '',
          options: o,
          answer: a,
          inline: j['inline'] as bool? ?? false,
        );
      case 'arrange':
        return ArrangeQuestion(
          prompt: prompt,
          explain: explain,
          speech: speech,
          stimulus: stimulus,
          answer: strings('answer', min: 2),
          distractors: j['distractors'] == null ? const [] : strings('distractors'),
          separator: j['separator'] as String? ?? ' ',
        );
      case 'match' || 'memory':
        final raw = j['pairs'];
        if (raw is! List || raw.length < 2) throw const FormatException('"pairs" cần ít nhất 2 cặp');
        final pairs = <(String, String)>[];
        for (final p in raw) {
          if (p is! List || p.length != 2) throw const FormatException('mỗi cặp trong "pairs" phải có đúng 2 mục');
          pairs.add(('${p[0]}', '${p[1]}'));
        }
        if (type == 'memory') return MemoryQuestion(prompt: prompt, explain: explain, speech: speech, pairs: pairs);
        if (pairs.length < 3) throw const FormatException('trò nối cần ít nhất 3 cặp');
        return MatchQuestion(prompt: prompt, explain: explain, speech: speech, pairs: pairs);
      case 'sort':
        final groups = strings('groups', min: 2);
        final raw = j['items'];
        if (raw is! List || raw.length != groups.length) {
          throw const FormatException('"items" phải có một danh sách cho mỗi nhóm trong "groups"');
        }
        return SortQuestion(
          prompt: prompt,
          explain: explain,
          speech: speech,
          groups: groups,
          items: [for (final g in raw) [for (final x in g as List) '$x']],
        );
      case 'maze':
        // A new random maze each time: lead [walker] to [goal] around [wall].
        final g = G(r, langs.length == 1 ? langs.first : Lang.vi);
        final n = (j['size'] as int? ?? 5).clamp(3, 7);
        final walker = req('walker'), goalIcon = req('goal'), wall = opt('wall') ?? '🌳';
        final start = 0, goal = n * n - 1;
        final path = randomPath(g, n, n, start, goal, minLen: n + n + 1).toSet();
        return PathQuestion(
          prompt: prompt,
          explain: explain,
          speech: speech,
          rows: n,
          cols: n,
          cells: [
            for (var i = 0; i < n * n; i++)
              if (i == start) walker else if (i == goal) goalIcon else if (path.contains(i) || g.chance(0.3)) '' else wall,
          ],
          start: start,
          goal: goal,
          rule: PathRule.open,
          walker: walker,
          goalIcon: goalIcon,
          wall: wall,
        );
      case 'sudoku':
        // A new random puzzle each time from 3 or 4 [symbols].
        final g = G(r, Lang.vi);
        final syms = strings('symbols', min: 3);
        if (syms.length > 4) throw const FormatException('sudoku dùng 3 hoặc 4 hình trong "symbols"');
        final n = syms.length;
        final sq = latinSquare(g, n);
        final blanks = g.sample(List.generate(n * n, (i) => i), j['blanks'] as int? ?? (n == 3 ? 4 : 6)).toSet();
        return GridFillQuestion(
          prompt: prompt,
          explain: explain,
          speech: speech,
          n: n,
          symbols: syms,
          given: [for (var i = 0; i < n * n; i++) blanks.contains(i) ? null : syms[sq[i ~/ n][i % n]]],
        );
      case 'select':
        final cells = strings('cells', min: 2);
        final raw = j['targets'];
        if (raw is! List || raw.isEmpty) throw const FormatException('"targets" cần ít nhất 1 ô');
        final targets = <int>{};
        for (final t in raw) {
          final i = t is int ? t : cells.indexOf('$t');
          if (i < 0 || i >= cells.length) throw FormatException('ô "$t" trong "targets" không có trong "cells"');
          targets.add(i);
        }
        return SelectQuestion(
          prompt: prompt,
          explain: explain,
          speech: speech,
          stimulus: stimulus,
          cols: j['cols'] as int? ?? min(4, cells.length),
          cells: cells,
          targets: targets,
          anyOne: j['one'] as bool? ?? false,
          chips: j['chips'] as bool? ?? false,
        );
    }
    throw FormatException('"type" không hợp lệ: "$type" '
        '(dùng choice, truefalse, fill, arrange, match, memory, sort, select, maze, sudoku)');
  }
}

/// Lesson for [game] honouring its questions file, or null to use the
/// generator as usual.
List<Question>? customLesson(GameDef game, G g, List<Question> Function(int count) generated) {
  final c = ContentPack.current?.games[game.code];
  if (c == null || c.mode == ContentMode.generated) return null;
  final mine = g.shuffled(forAge(c.forLang(g.lang), g));
  if (mine.isEmpty) return null;
  final count = c.count ?? (game.lesson != null ? mine.length : game.count);
  final take = c.mode == ContentMode.mix && c.perLesson != null ? min(c.perLesson!, count) : count;
  final out = [for (final q in mine.take(take)) q.build(g.r)];
  if (c.mode == ContentMode.mix && out.length < count) {
    out.addAll(generated(count - out.length));
  }
  return out;
}

/// Questions whose "do_kho" suits the child's age; all of them when none
/// does (or the age is not known).
List<CustomQuestion> forAge(List<CustomQuestion> qs, G g) {
  final age = g.age;
  if (age == null) return qs;
  final fit = [for (final q in qs) if (age.allows(q.difficulty)) q];
  return fit.isEmpty ? qs : fit;
}

/// For practice: a maker that sometimes (mix) or always (custom) picks one
/// of your questions.
GameMaker customMaker(GameDef game) {
  final c = ContentPack.current?.games[game.code];
  if (c == null || c.mode == ContentMode.generated) return game.make;
  return (g) {
    final mine = forAge(c.forLang(g.lang), g);
    if (mine.isEmpty || (c.mode == ContentMode.mix && g.chance(0.5))) return game.make(g);
    return g.pick(mine).build(g.r);
  };
}
