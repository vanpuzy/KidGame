// Lists every sentence the app can read aloud, for the voice pack
// (server: `dart run bin/server.dart prerender`, see server/README.md).
//
// Runs only when asked (it plays every game many times):
//   PowerShell: $env:VOICE_TEXTS='server/voice_texts.json'; flutter test test/voice_texts_test.dart
//
// Sentences with the child's name, random numbers beyond what was drawn
// here, etc. are not listed: the app reads those with the home server, Piper
// or the device voice.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game_kid/activities/coloring.dart';
import 'package:game_kid/activities/tracing.dart';
import 'package:game_kid/data/ages.dart';
import 'package:game_kid/data/content_pack.dart';
import 'package:game_kid/data/exam.dart';
import 'package:game_kid/data/levels.dart';
import 'package:game_kid/models/game.dart';
import 'package:game_kid/services/audio.dart';
import 'package:game_kid/widgets/glyph.dart';

void main() {
  final out = Platform.environment['VOICE_TEXTS'] ?? '';

  test('list the sentences for the voice pack', () async {
    final files = <String>[
      for (final dir in [ContentPack.questionsDir, ContentPack.packsDir])
        for (final f in Directory(dir).listSync().whereType<File>())
          if (f.path.endsWith('.json') && !f.uri.pathSegments.last.startsWith('_')) '$dir${f.uri.pathSegments.last}',
    ];
    final games = await ContentPack.loadFiles(files, (p) => File(p).readAsString());
    ContentPack.current = ContentPack(
      media: ContentPack.parseMedia(File(ContentPack.mediaFile).readAsStringSync()),
      games: games,
    );

    final texts = {for (final l in Lang.values) l: <String>{}};
    void add(Lang l, String t) {
      final n = normalizeSpeech(t, l);
      // Long passages are rare and costly to read ahead.
      if (n.isNotEmpty && n.length <= 300 && !Glyph.hasToken(n)) texts[l]!.add(n);
    }

    final seeds = int.tryParse(Platform.environment['VOICE_SEEDS'] ?? '') ?? 25;
    for (final lang in Lang.values) {
      // Every game, every age, many draws: generated questions.
      for (final game in allGames) {
        if (lang == Lang.vi) add(lang, game.title);
        for (final age in <AgeBand?>[null, ...AgeBand.all]) {
          for (var seed = 0; seed < seeds; seed++) {
            try {
              for (final q in buildGameLesson(game, G(Random(seed * 7919 + game.code.hashCode), lang, age))) {
                for (final t in speechTexts(q, lang)) {
                  add(lang, t);
                }
              }
            } catch (_) {}
          }
        }
      }
      // Every book question.
      for (final g in games.values) {
        for (final cq in g.forLang(lang)) {
          try {
            for (final t in speechTexts(cq.build(Random(1)), lang)) {
              add(lang, t);
            }
          } catch (_) {}
        }
      }
    }

    // Fixed sentences written in the app's screens.
    for (final t in _fixedPhrases()) {
      add(_vietnamese.hasMatch(t) ? Lang.vi : Lang.en, t);
    }
    for (var n = 3; n <= 30; n++) {
      add(Lang.vi, '$n câu đúng liên tiếp!');
      add(Lang.en, '$n in a row!');
    }
    for (final p in coloringPictures) {
      add(Lang.vi, coloringIntro(p));
      add(Lang.vi, p.vi);
    }
    // Grade-1 review: the fixed tests, plus many draws of every kind.
    void addExam(Iterable<ExamItem> items) {
      for (final e in items) {
        for (final t in speechTexts(e.question, Lang.vi)) {
          add(Lang.vi, t);
        }
        if (e.question.explain != null) add(Lang.vi, e.question.explain!);
      }
    }
    for (final level in ExamLevel.values) {
      for (var n = 1; n <= examCount; n++) {
        addExam(buildExam(level, n));
      }
    }
    for (final t in examTypes) {
      for (var seed = 0; seed < seeds; seed++) {
        addExam(buildTypeReview(t, Random(seed)));
      }
    }
    add(Lang.vi, 'Đúng rồi!');
    for (final s in traceSets) {
      for (final i in s.items) {
        add(Lang.vi, traceIntro(i));
      }
    }

    final json = {
      '_ghi_chu': 'Tự sinh bởi test/voice_texts_test.dart; mỗi câu đã chuẩn hoá như app đọc.',
      for (final l in Lang.values) l.name: (texts[l]!.toList()..sort()),
    };
    // ignore: avoid_print
    print('voice texts: ${[for (final l in Lang.values) '${l.name} ${texts[l]!.length}'].join(', ')}');
    expect(texts[Lang.vi], isNotEmpty);
    File(out).writeAsStringSync(const JsonEncoder.withIndent(' ').convert(json));
  }, skip: out.isEmpty ? 'set VOICE_TEXTS=<file> to list the voice pack sentences' : null);
}

final _vietnamese = RegExp('[àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ]', caseSensitive: false);

/// String literals said by the screens: in `say(...)` / `_t(...)` lines and
/// in the praise lists. No interpolation (those hold names and numbers).
Iterable<String> _fixedPhrases() sync* {
  final lit = RegExp(r"'((?:[^'\\$]|\\.)*)'");
  for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
    if (!f.path.endsWith('.dart')) continue;
    var inList = false;
    for (final line in f.readAsLinesSync()) {
      if (RegExp(r'_praises(Vi|En)\s*=|static const _names\s*=').hasMatch(line)) inList = true;
      final speaks = inList || line.contains('say(') || line.contains('_t(') || RegExp(r"\ben \?|\? '").hasMatch(line);
      if (speaks) {
        for (final m in lit.allMatches(line)) {
          final s = m[1]!.replaceAll(r"\'", "'");
          if (RegExp(r'[A-Za-zÀ-ỹ]{2}').hasMatch(s) && !s.contains('/') && !s.startsWith('package:')) yield s;
        }
      }
      if (inList && line.contains('];')) inList = false;
    }
  }
}
