import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../models/game.dart';

/// Ready-made voice clips: every sentence the app can say, read once by the
/// home server with a natural voice (VieNeu) and stored as small files
/// (`dart run bin/server.dart prerender`, see server/README.md).
///
/// The pack is a plain folder, `voice/`, so it can be served by the home
/// server or any static host (S3, CloudFront ...):
///   `voice/info.json`: `{"format": "mp3", "variants": ["vi", "vi-be", ...]}`
///   `voice/VARIANT/KEY.FORMAT`: one clip per sentence; KEY = [voiceKey]
/// Variants: `vi`, `en`, and `vi-be` / `en-be` for "giọng bé con".
///
/// The phone keeps every clip it has fetched, and fetches a lesson's clips
/// when the lesson opens ([prefetch]), so a level played once at home (or
/// anywhere online) can be heard again offline.
class VoicePack {
  VoicePack._();
  static final instance = VoicePack._();

  /// Built in: `--dart-define=VOICE_PACK=https://.../voice/`.
  static const builtIn = String.fromEnvironment('VOICE_PACK');

  /// Where the pack is (ends with '/'), or null when none was found.
  String? _base;
  String? get base => _base;
  String _format = 'mp3';
  final Set<String> _variants = {};

  bool get available => _base != null;
  int get clipCount => _count;
  int _count = 0;

  /// Sentences the pack does not have (asked once).
  final Set<String> _missing = {};

  /// Web: recent clips in memory (the browser has no app folder).
  final Map<String, Uint8List> _mem = {};

  /// After a network error, stop asking for a while (offline phone).
  DateTime _offlineUntil = DateTime(2000);

  String? _dir;

  /// Looks for a pack at each candidate address (a server or web root);
  /// the first with `voice/info.json` wins.
  Future<void> find(Iterable<String> roots) async {
    for (final root in roots) {
      if (root.isEmpty) continue;
      final b = root.endsWith('/voice/') ? root : '${root.replaceAll(RegExp(r'/+$'), '')}/voice/';
      try {
        final r = await http.get(Uri.parse('${b}info.json')).timeout(const Duration(seconds: 4));
        if (r.statusCode != 200) continue;
        final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
        _format = '${j['format'] ?? 'mp3'}';
        _variants
          ..clear()
          ..addAll([for (final v in (j['variants'] as List? ?? const [])) '$v']);
        _count = (j['count'] as num?)?.toInt() ?? 0;
        _base = b;
        _missing.clear();
        await _saveBase(b);
        return;
      } catch (_) {}
    }
    // Offline phone: keep using the clips it already has.
    _base ??= await _savedBase();
  }

  static String variant(Lang lang, bool cute) => '${lang.name}${cute ? '-be' : ''}';

  /// A clip for [text] (already normalized, see normalizeSpeech), or null.
  Future<Source?> source(String text, Lang lang, bool cute) async {
    final v = _pick(lang, cute);
    if (v == null) return null;
    final key = voiceKey(text);
    final id = '$v/$key';
    if (_missing.contains(id)) return null;
    if (kIsWeb) {
      final bytes = _mem[id] ?? await _fetch(id);
      if (bytes == null) return null;
      _remember(id, bytes);
      return BytesSource(bytes, mimeType: _format == 'mp3' ? 'audio/mpeg' : 'audio/wav');
    }
    final file = await _file(id);
    if (file != null && file.existsSync()) return DeviceFileSource(file.path);
    final bytes = await _fetch(id);
    if (bytes == null || file == null) return null;
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);
    return DeviceFileSource(file.path);
  }

  /// Fetches (and keeps) the clips of these sentences in the background.
  Future<void> prefetch(Iterable<String> texts, Lang lang, bool cute) async {
    final v = _pick(lang, cute);
    if (v == null) return;
    final todo = <String>[
      for (final t in texts.toSet())
        if (t.isNotEmpty && !_missing.contains('$v/${voiceKey(t)}')) '$v/${voiceKey(t)}',
    ];
    // A few at a time, so the lesson's own requests are not held up.
    var i = 0;
    Future<void> worker() async {
      while (i < todo.length) {
        final id = todo[i++];
        if (DateTime.now().isBefore(_offlineUntil)) return;
        if (kIsWeb) {
          if (_mem.containsKey(id)) continue;
          final b = await _fetch(id);
          if (b != null) _remember(id, b);
        } else {
          final f = await _file(id);
          if (f == null || f.existsSync()) continue;
          final b = await _fetch(id);
          if (b != null) {
            await f.parent.create(recursive: true);
            await f.writeAsBytes(b, flush: true);
          }
        }
      }
    }

    await Future.wait([for (var k = 0; k < 3; k++) worker()]);
  }

  String? _pick(Lang lang, bool cute) {
    if (_base == null) return null;
    final want = variant(lang, cute);
    if (_variants.isEmpty || _variants.contains(want)) return want;
    // No cute clips: the normal voice beats none.
    final plain = variant(lang, false);
    return _variants.contains(plain) ? plain : null;
  }

  Future<Uint8List?> _fetch(String id) async {
    final b = _base;
    if (b == null || DateTime.now().isBefore(_offlineUntil)) return null;
    try {
      final r = await http.get(Uri.parse('$b$id.$_format')).timeout(const Duration(seconds: 6));
      if (r.statusCode == 200 && r.bodyBytes.length > 100) return r.bodyBytes;
      // 404 (or a static host's 403): this sentence was not read ahead.
      _missing.add(id);
    } catch (_) {
      _offlineUntil = DateTime.now().add(const Duration(seconds: 30));
    }
    return null;
  }

  void _remember(String id, Uint8List bytes) {
    _mem.remove(id);
    _mem[id] = bytes;
    while (_mem.length > 400) {
      _mem.remove(_mem.keys.first);
    }
  }

  Future<File?> _file(String id) async {
    try {
      _dir ??= '${(await getApplicationSupportDirectory()).path}/voice_pack';
      return File('$_dir/$id.$_format');
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveBase(String b) async {
    if (kIsWeb) return;
    try {
      final f = await _file('info');
      if (f == null) return;
      await f.parent.create(recursive: true);
      await f.writeAsString(jsonEncode({'base': b, 'format': _format, 'variants': _variants.toList()}));
    } catch (_) {}
  }

  Future<String?> _savedBase() async {
    if (kIsWeb) return null;
    try {
      final f = await _file('info');
      if (f == null || !f.existsSync()) return null;
      final j = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      _format = '${j['format']}';
      _variants.addAll([for (final v in j['variants'] as List) '$v']);
      return '${j['base']}';
    } catch (_) {
      return null;
    }
  }
}

/// File name of a sentence's clip: two 32-bit FNV-1a hashes (of the UTF-8
/// bytes forwards and backwards), 16 hex digits. Must match voiceKey in
/// server/bin/server.dart. Written with plain arithmetic so the web build
/// (no 64-bit integers) gets the same answer.
String voiceKey(String text) {
  final bytes = utf8.encode(text);
  int fnv(Iterable<int> bs) {
    var h = 0x811c9dc5;
    for (final b in bs) {
      h = (h ^ b) % 4294967296;
      // h * 16777619 mod 2^32, as 2^24 + 403, without leaving 2^53.
      h = (h * 403 + (h % 256) * 16777216) % 4294967296;
    }
    return h;
  }

  String hex(int v) => v.toRadixString(16).padLeft(8, '0');
  return hex(fnv(bytes)) + hex(fnv(bytes.reversed));
}
