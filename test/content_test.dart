import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kid/data/content.dart';
import 'package:game_kid/data/content_pack.dart';
import 'package:game_kid/data/levels.dart';
import 'package:game_kid/models/game.dart';
import 'package:game_kid/models/question.dart';
import 'package:game_kid/screens/lesson_screen.dart';
import 'package:game_kid/state/app_state.dart';
import 'package:game_kid/widgets/glyph.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Every file path a question refers to (image, video, img: options).
Iterable<String> _paths(CustomQuestion q) sync* {
  for (final k in ['image', 'video']) {
    final v = q.json[k];
    if (v is String && v.isNotEmpty) yield v;
  }
  void walk(Object? x, List<String> out) {
    if (x is String && x.startsWith('img:')) out.add(x.substring(4));
    if (x is List) {
      for (final y in x) {
        walk(y, out);
      }
    }
  }

  final out = <String>[];
  for (final k in ['options', 'pairs', 'cells', 'items', 'answer', 'picture']) {
    walk(q.json[k], out);
  }
  yield* out;
}

void _expectFile(String path, String where) {
  if (ContentPack.isUrl(path)) return;
  expect(File(ContentPack.resolve(path)).existsSync(), isTrue, reason: '$where: không tìm thấy file "$path"');
}

void main() {
  final dir = Directory(ContentPack.questionsDir);
  final files = dir.listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList();
  final codes = allGames.map((g) => g.code).toSet();

  test('media.json is valid and its pictures exist', () {
    final media = ContentPack.parseMedia(File(ContentPack.mediaFile).readAsStringSync());
    expect(media, isNotEmpty);
    for (final m in media.values) {
      if (m.image != null) _expectFile(m.image!, 'media.json "${m.key}"');
    }
  });

  test('one questions file per game, every file valid', () {
    final named = files.map((f) => f.uri.pathSegments.last).where((n) => !n.startsWith('_')).toSet();
    expect(named, {for (final c in codes) '$c.json'});
    for (final f in files) {
      final name = f.uri.pathSegments.last;
      final GameContent g;
      try {
        g = GameContent.parse(f.readAsStringSync());
      } on FormatException catch (e) {
        fail('$name: ${e.message}');
      }
      expect(codes, contains(g.code), reason: name);
      if (!name.startsWith('_')) {
        expect(name, '${g.code}.json', reason: 'code trong file phải trùng tên file');
        for (var i = 0; i < g.questions.length; i++) {
          for (final p in _paths(g.questions[i])) {
            _expectFile(p, '$name câu ${i + 1}');
          }
        }
      }
    }
  });

  group('packs/ (made by tool/own/build.py, tool/lop1.py)', () {
    final packDir = Directory(ContentPack.packsDir);
    final packFiles = packDir.existsSync()
        ? (packDir.listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList()
          ..sort((a, b) => a.path.compareTo(b.path)))
        : <File>[];
    final pubspec = File('pubspec.yaml').readAsLinesSync().map((l) => l.trim()).toSet();

    test('every pack is valid, builds, and its pictures are bundled', () {
      for (final f in packFiles) {
        final name = f.uri.pathSegments.last;
        final GameContent g;
        try {
          g = GameContent.parse(f.readAsStringSync());
        } on FormatException catch (e) {
          fail('$name: ${e.message}');
        }
        expect(codes, contains(g.code), reason: name);
        for (var i = 0; i < g.questions.length; i++) {
          final q = g.questions[i];
          q.build(Random(i));
          for (final p in _paths(q)) {
            _expectFile(p, '$name câu ${i + 1}');
            final folder = ContentPack.resolve(p).substring(0, ContentPack.resolve(p).lastIndexOf('/') + 1);
            expect(pubspec, contains('- $folder'), reason: '$name: thư mục "$folder" chưa có trong pubspec.yaml');
          }
        }
      }
    });

    testWidgets('a few questions of each pack render', (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final state = await AppState.load();
      state.setVoice(false);
      state.setSfx(false);
      for (final f in packFiles) {
        final g = GameContent.parse(f.readAsStringSync());
        for (final cq in g.questions.take(3)) {
          await tester.pumpWidget(AppScope(
            state: state,
            child: MaterialApp(
              home: LessonScreen(key: UniqueKey(), questions: [cq.build(Random(1))], color: Colors.green, levelId: 'L1'),
            ),
          ));
          await tester.pump(const Duration(milliseconds: 300));
          expect(tester.takeException(), isNull, reason: '${f.uri.pathSegments.last}: ${cq.json['prompt']}');
          // A missing picture only shows a red box, so check the paths drawn.
          for (final w in tester.widgetList<ContentImage>(find.byType(ContentImage))) {
            expect(File(w.path).existsSync(), isTrue, reason: '${f.uri.pathSegments.last}: ảnh "${w.path}" không tải được');
          }
        }
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });
  });

  group('the template _mau.json', () {
    final template = GameContent.parse(File('${ContentPack.questionsDir}_mau.json').readAsStringSync());

    test('has every question type and they all build', () {
      final types = template.questions.map((q) => q.type).toSet();
      expect(types, containsAll(['choice', 'truefalse', 'fill', 'arrange', 'match', 'memory', 'sort', 'select']));
      final built = template.questions.map((q) => q.build(Random(1))).toList();
      expect(built.whereType<ChoiceQuestion>(), isNotEmpty);
      final byText = template.questions.first.build(Random(3)) as ChoiceQuestion;
      expect(byText.options[byText.answer], '🍎', reason: 'answer given as text');
    });

    test('custom and mix modes shape the lesson', () {
      final game = allGames.first;
      final g = G(Random(2), Lang.vi);
      ContentPack.current = ContentPack(media: const {}, games: {game.code: template});
      addTearDown(() => ContentPack.current = null);
      final custom = buildGameLesson(game, g);
      expect(custom.length, 5, reason: 'count: 5');

      final one = GameContent(code: game.code, mode: ContentMode.mix, questions: template.questions.take(1).toList());
      ContentPack.current = ContentPack(media: const {}, games: {game.code: one});
      final mixed = buildGameLesson(game, g);
      expect(mixed.length, game.count);
      expect(mixed.first.prompt, 'Đâu là quả táo?');

      // English lessons only get the English question.
      final en = buildGameLesson(game, G(Random(2), Lang.en));
      expect(en.first.prompt, isNot('Đâu là quả táo?'));
    });

    test('a broken question names the file problem', () {
      expect(
        () => GameContent.parse('{"code":"L1_G01","mode":"custom","questions":[{"prompt":"?","options":["a","b"],"answer":"c"}]}'),
        throwsA(isA<FormatException>().having((e) => e.message, 'message', contains('câu hỏi số 1'))),
      );
      expect(() => GameContent.parse('{"code":"L1_G01","mode":"abc"}'), throwsFormatException);
    });

    testWidgets('template questions render (pictures included)', (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final state = await AppState.load();
      state.setVoice(false);
      state.setSfx(false);
      for (final cq in template.questions.where((q) => q.json['video'] == null)) {
        await tester.pumpWidget(AppScope(
          state: state,
          child: MaterialApp(
            home: LessonScreen(key: UniqueKey(), questions: [cq.build(Random(1))], color: Colors.green, levelId: 'L1'),
          ),
        ));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull, reason: cq.json['prompt'] as String);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });
  });

  testWidgets('media.json swaps an emoji for a picture and renames it', (tester) async {
    ContentPack.current = ContentPack(
      media: {'🐄': const MediaItem(key: '🐄', vi: 'con bò vàng', image: 'images/_mau.png')},
      games: const {},
    );
    addTearDown(() => ContentPack.current = null);
    expect(nameIn(Lang.vi, '🐄'), 'con bò vàng');
    expect(nameIn(Lang.en, '🐄'), 'dairy cow', reason: 'no English override: keep built-in');
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Center(child: Glyph('🐄')))));
    expect(find.byType(ContentImage), findsOneWidget);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Center(child: Glyph('sil:🐄')))));
    expect(find.byType(ContentImage), findsOneWidget, reason: 'silhouettes use the picture too');
  });
}
