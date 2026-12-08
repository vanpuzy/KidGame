// Keeps data/content/index.json in step with the question files.
//
// The app reads only the index at startup and loads a game's questions the
// first time it is played (ContentPack.ensure). After adding or editing
// question files, regenerate it:
//   PowerShell: $env:UPDATE_INDEX='1'; flutter test test/content_index_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kid/data/content_pack.dart';

void main() {
  test('data/content/index.json matches the question files', () async {
    final files = <String>[
      for (final dir in [ContentPack.questionsDir, ContentPack.packsDir])
        if (Directory(dir).existsSync())
          for (final f in Directory(dir).listSync().whereType<File>())
            if (f.path.endsWith('.json') && !f.uri.pathSegments.last.startsWith('_'))
              '$dir${f.uri.pathSegments.last}',
    ]..sort();

    // Which files hold which game (a file holds one game).
    final byCode = <String, List<String>>{};
    for (final path in files) {
      final code = GameContent.parse(File(path).readAsStringSync()).code;
      (byCode[code] ??= []).add(path);
    }
    final errors = <String>[];
    final games = await ContentPack.loadFiles(files, (p) => File(p).readAsString(), errors: errors);
    expect(errors, isEmpty);

    final codes = games.keys.toList()..sort();
    final json = const JsonEncoder.withIndent(' ').convert({
      '_ghi_chu': 'Tự sinh từ questions/ và packs/: đừng sửa tay. '
          'Chạy lại: \$env:UPDATE_INDEX=\'1\'; flutter test test/content_index_test.dart',
      'games': {
        for (final c in codes) c: GameIndex.of(games[c]!, byCode[c] ?? const []).toJson(),
      },
    });
    final out = File(ContentPack.indexFile);
    if (Platform.environment['UPDATE_INDEX'] == '1') {
      out.writeAsStringSync('$json\n');
    }
    expect(out.existsSync(), isTrue, reason: 'Missing ${ContentPack.indexFile}: run with UPDATE_INDEX=1');
    // Git on Windows may check the file out with CRLF line ends.
    expect(out.readAsStringSync().replaceAll('\r\n', '\n').trim(), json.trim(),
        reason: '${ContentPack.indexFile} is stale: run with UPDATE_INDEX=1');

    // Loading through the index gives the same questions as reading everything.
    final pack = ContentPack(media: const {}, games: const {}, index: GameIndex.parseAll(json), bundle: _FileBundle());
    await pack.ensure(codes);
    for (final c in codes) {
      expect(pack.games[c]!.questions.length, games[c]!.questions.length, reason: c);
    }
  });
}

class _FileBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async => ByteData.sublistView(await File(key).readAsBytes());
}
