import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game_kid/data/levels.dart';
import 'package:game_kid/models/game.dart';
import 'package:game_kid/services/audio.dart';
import 'package:game_kid/services/voice_pack.dart';
import 'package:game_kid/widgets/glyph.dart';

void main() {
  test('clip names are plain FNV-1a, the same as the server', () {
    // Reference values from a 32-bit FNV-1a written independently.
    expect(voiceKey('Giỏi quá!'), 'ca2ca5180b97c366');
    expect(voiceKey('Con vật nào kêu meo meo?'), 'c7a9563fd5b6e18f');
    expect(voiceKey(''), '811c9dc5811c9dc5');
    // The server must use the very same function.
    final server = File('server/bin/server.dart').readAsStringSync();
    expect(server, contains('h = (h * 403 + (h % 256) * 16777216) % 4294967296;'));
    expect(server, contains('return hex(fnv(bytes)) + hex(fnv(bytes.reversed));'));
  });

  test('the sentences of a lesson never read picture codes', () {
    for (final lang in Lang.values) {
      for (final game in allGames) {
        for (final q in buildGameLesson(game, G(Random(3), lang))) {
          for (final t in speechTexts(q, lang)) {
            expect(Glyph.hasToken(t), isFalse, reason: '${game.code}: $t');
          }
        }
      }
    }
  });

  test('picture tokens are found inside longer text', () {
    expect(Glyph.hasToken('Vật nuôi: img:images/a.webp, img:images/b.webp'), isTrue);
    expect(Glyph.hasToken('1: rot:-5:1, rot:0:1'), isTrue);
    expect(Glyph.hasToken('Đúng: 3 quả táo'), isFalse);
  });
}
