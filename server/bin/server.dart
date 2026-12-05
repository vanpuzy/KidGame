// Home server for the Bé Thông Minh app: reads questions aloud, and serves
// the web app itself, so every computer, tablet and phone on the same Wi-Fi
// can play at http://<this computer's IP>:8080 with no Internet.
//
//   GET /tts?text=...&lang=vi|en[&slow=1][&cute=1]   -> audio (wav or mp3)
//          cute=1: higher, child-like voice
//   GET /health                             -> {"engine": ..., "langs": [...]}
//   GET /voice/...                          -> the voice pack (VOICE_DIR)
//   GET /anything-else                      -> the web app (WEB_DIR)
//
// Voice pack: every sentence of the app read ahead, as small mp3 files the
// app plays first (and the phone keeps, for offline play). Make it with
//   dart run bin/server.dart prerender [voice_texts.json]
// (list the sentences first: see server/README.md). The folder can also be
// uploaded next to the web app on any static host (S3, CloudFront ...).
//
// Voices, best first (see server/README.md):
//   vieneu — VieNeu-TTS, a natural Vietnamese + English voice running on this
//            computer (offline). Start it separately; used when it answers at
//            VIENEU_URL.
//   piper  — the offline Piper voice "vais1000" run here by sherpa-onnx,
//            Vietnamese only. The fallback whenever VieNeu is not running.
//   google — Google Cloud TTS, only if GOOGLE_TTS_API_KEY is set (online).
//
// Every sentence is synthesized once and cached on disk.
//
// Environment:
//   PORT                (default 8080)
//   TTS_CACHE_DIR       (default ./tts_cache)
//   WEB_DIR             (default ../build/web) the built web app to serve;
//                       build it with `flutter build web`
//   VOICE_DIR           (default ./voice_pack) the voice pack
//   TTS_RATE            new sentences per minute per visitor (default 0 = no
//                       limit; set it on a public server, e.g. 60). Cached
//                       sentences are always served.
//   TTS_QUEUE           most sentences waiting for VieNeu (default 30); more
//                       get 503 and the app reads them with another voice
//   TRUST_PROXY=1       behind a reverse proxy (Caddy, nginx): take the
//                       visitor's address from X-Forwarded-For
//   VIENEU_URL          (default http://localhost:8000) VieNeu-TTS API server
//   VIENEU_VOICE        (default "Ngọc Huyền") normal voice
//   VIENEU_VOICE_CUTE   (default "Ngọc Linh") voice for "giọng bé con"
//   PIPER_DATA          (default ../assets/piper/vi) tokens.txt + espeak-ng-data
//   PIPER_MODEL         (default ./voices/vi_VN-vais1000-medium.onnx)
//   SHERPA_LIB_DIR      folder with the sherpa-onnx native library (auto)
//   GOOGLE_TTS_API_KEY  use Google Cloud TTS instead
//   VOICE_VI / VOICE_EN Google voice names
import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:sherpa_onnx/sherpa_onnx.dart' as so;

final _env = Platform.environment;
final _cacheDir = Directory(_env['TTS_CACHE_DIR'] ?? 'tts_cache');
final _webDir = Directory(_env['WEB_DIR'] ?? '../build/web');
final _voiceDir = Directory(_env['VOICE_DIR'] ?? 'voice_pack');
final _apiKey = _env['GOOGLE_TTS_API_KEY'] ?? '';
final _rate = int.tryParse(_env['TTS_RATE'] ?? '') ?? 0;
final _queueMax = int.tryParse(_env['TTS_QUEUE'] ?? '') ?? 30;
final _trustProxy = _env['TRUST_PROXY'] == '1';

const _modelUrl = 'https://huggingface.co/csukuangfj/vits-piper-vi_VN-vais1000-medium/'
    'resolve/3d92898cf942406c23330da466a831d3d923c2a2/vi_VN-vais1000-medium.onnx';
const _modelBytes = 63201425;

so.OfflineTts? _piper;
final _inflight = <String, Future<(List<int>, String)>>{};

Future<void> main(List<String> args) async {
  if (args.isNotEmpty && args.first == 'prerender') {
    exit(await _prerender(args.skip(1).toList()));
  }
  await _cacheDir.create(recursive: true);
  if (_apiKey.isEmpty) {
    try {
      await _startPiper();
    } catch (e) {
      stderr.writeln('Piper voice not available: $e');
    }
  }
  final port = int.tryParse(_env['PORT'] ?? '') ?? 8080;
  final HttpServer server;
  try {
    server = await HttpServer.bind(InternetAddress.anyIPv4, port);
  } on SocketException {
    stderr.writeln('Port $port is already in use: the voice server may already be '
        'running (check http://localhost:$port/health), or set PORT to another port.');
    exit(1);
  }
  await _vieneuUp(force: true);
  stdout.writeln('Voice: ${_engineName()}  (VieNeu-TTS ${_vieneuOk ? 'found' : 'not running'} at $_vieneuUrl)');
  stdout.writeln('Cache: ${_cacheDir.absolute.path}');
  if (File('${_webDir.path}/index.html').existsSync()) {
    stdout.writeln('Web app: ${_webDir.absolute.path}');
    for (final ip in await _lanAddresses()) {
      stdout.writeln('  Open on any device on this Wi-Fi: http://$ip:$port');
    }
    stdout.writeln('  On this computer: http://localhost:$port');
  } else {
    stdout.writeln('Web app: not built (run `flutter build web` in the app folder to serve it here)');
  }
  await for (final req in server) {
    _handle(req);
  }
}

Future<List<String>> _lanAddresses() async {
  try {
    final list = await NetworkInterface.list(type: InternetAddressType.IPv4);
    return [
      for (final i in list)
        for (final a in i.addresses)
          if (!a.isLoopback && !a.address.startsWith('169.254.')) a.address,
    ];
  } catch (_) {
    return const [];
  }
}

String _engineName() => _apiKey.isNotEmpty ? 'google' : (_vieneuOk ? 'vieneu' : (_piper != null ? 'piper' : 'none'));

/// Languages the server can read right now.
List<String> _langs() => _apiKey.isNotEmpty || _vieneuOk ? const ['vi', 'en'] : (_piper != null ? const ['vi'] : const []);

// ---------------------------------------------------------------- vieneu

final _vieneuUrl = (_env['VIENEU_URL'] ?? 'http://localhost:8000').replaceAll(RegExp(r'/+$'), '');
final _vieneuVoice = _env['VIENEU_VOICE'] ?? 'Ngọc Huyền';
final _vieneuCute = _env['VIENEU_VOICE_CUTE'] ?? 'Ngọc Linh';
const _vieneuRate = 48000;
bool _vieneuOk = false;
DateTime _vieneuChecked = DateTime(2000);

/// Whether VieNeu-TTS answers; checked at most every 30 seconds, so it is
/// picked up when started after this server, and skipped when stopped.
Future<bool> _vieneuUp({bool force = false}) async {
  if (!force && DateTime.now().difference(_vieneuChecked) < const Duration(seconds: 30)) return _vieneuOk;
  _vieneuChecked = DateTime.now();
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 2);
  try {
    final res = await (await client.getUrl(Uri.parse('$_vieneuUrl/health'))).close().timeout(const Duration(seconds: 3));
    await res.drain<void>();
    final ok = res.statusCode == 200;
    if (ok != _vieneuOk) stdout.writeln(ok ? 'VieNeu-TTS is up: using it' : 'VieNeu-TTS stopped: using Piper');
    _vieneuOk = ok;
  } catch (_) {
    if (_vieneuOk) stdout.writeln('VieNeu-TTS stopped: using Piper');
    _vieneuOk = false;
  } finally {
    client.close(force: true);
  }
  return _vieneuOk;
}

/// VieNeu on a CPU reads one sentence at a time (it answers 429 otherwise),
/// so requests wait in line.
Future<void> _vieneuQueue = Future.value();

int _vieneuWaiting = 0;

Future<List<int>> _vieneu(String text, bool slow, bool cute, {int rate = _vieneuRate}) {
  final done = Completer<List<int>>();
  _vieneuWaiting++;
  _vieneuQueue = _vieneuQueue.then((_) async {
    try {
      done.complete(await _vieneuCall(text, slow, cute, rate));
    } catch (e, st) {
      done.completeError(e, st);
    } finally {
      _vieneuWaiting--;
    }
  });
  return done.future;
}

/// Too many sentences waiting for VieNeu: the visitor would wait too long.
class _Busy implements Exception {}

/// The visitor asked for too many new sentences this minute.
class _Limited implements Exception {}

// ---------------------------------------------------------------- limits

/// Sentences read for each visitor in the current minute.
final _spent = <String, int>{};
int _spentMinute = 0;

String _visitor(HttpRequest req) {
  if (_trustProxy) {
    final f = req.headers.value('x-forwarded-for');
    if (f != null && f.isNotEmpty) return f.split(',').first.trim();
  }
  return req.connectionInfo?.remoteAddress.address ?? '?';
}

/// Counts a new (not cached) sentence; false when over [_rate].
bool _allow(String who) {
  if (_rate <= 0) return true;
  final minute = DateTime.now().millisecondsSinceEpoch ~/ 60000;
  if (minute != _spentMinute) {
    _spent.clear();
    _spentMinute = minute;
  }
  final n = (_spent[who] ?? 0) + 1;
  if (n > _rate) return false;
  _spent[who] = n;
  return true;
}

Future<List<int>> _vieneuCall(String text, bool slow, bool cute, int sampleRate) async {
  final client = HttpClient();
  try {
    final req = await client.postUrl(Uri.parse('$_vieneuUrl/v1/audio/speech'));
    req.headers.contentType = ContentType.json;
    req.add(utf8.encode(jsonEncode({
      'model': 'vieneu-v3-turbo',
      'input': text,
      'voice': cute ? _vieneuCute : _vieneuVoice,
      'response_format': 'pcm',
      'sample_rate': sampleRate,
    })));
    final res = await req.close().timeout(const Duration(seconds: 60));
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in res) {
      bytes.add(chunk);
    }
    if (res.statusCode != 200) {
      throw HttpException('VieNeu ${res.statusCode}: ${utf8.decode(bytes.takeBytes(), allowMalformed: true)}');
    }
    final pcm = bytes.takeBytes();
    if (pcm.length < 1000) throw const FormatException('VieNeu returned no audio');
    // The API has no speed setting: the slow (turtle) button plays the same
    // audio a little slower.
    final rate = (sampleRate * (slow ? 0.8 : 1.0)).round();
    return _wavHeader(pcm.length ~/ 2 * 2, rate) + pcm.sublist(0, pcm.length ~/ 2 * 2);
  } finally {
    client.close(force: true);
  }
}

// ---------------------------------------------------------------- piper

Future<void> _startPiper() async {
  final data = _env['PIPER_DATA'] ?? '../assets/piper/vi';
  final model = File(_env['PIPER_MODEL'] ?? 'voices/vi_VN-vais1000-medium.onnx');
  if (!File('$data/tokens.txt').existsSync()) {
    throw StateError('missing $data/tokens.txt (set PIPER_DATA to the app\'s assets/piper/vi folder)');
  }
  if (!model.existsSync() || model.lengthSync() != _modelBytes) await _downloadModel(model);

  final lib = _env['SHERPA_LIB_DIR'] ?? await _sherpaLibDir();
  if (lib != null && Platform.isWindows) {
    // Load the bundled onnxruntime first, or Windows picks up an older one
    // from System32 and crashes.
    DynamicLibrary.open('$lib\\onnxruntime.dll');
  } else if (lib != null && Platform.isLinux) {
    DynamicLibrary.open('$lib/libonnxruntime.so');
  }
  so.initBindings(lib);
  _piper = so.OfflineTts(so.OfflineTtsConfig(
    model: so.OfflineTtsModelConfig(
      vits: so.OfflineTtsVitsModelConfig(
        model: model.path,
        tokens: '$data/tokens.txt',
        dataDir: '$data/espeak-ng-data',
      ),
      numThreads: 2,
      debug: false,
    ),
  ));
}

/// Where pub put the native library for this OS.
Future<String?> _sherpaLibDir() async {
  final (pkg, sub) = switch (Platform.operatingSystem) {
    'windows' => ('sherpa_onnx_windows', 'windows'),
    'linux' => ('sherpa_onnx_linux', 'linux/${_isArm ? 'aarch64' : 'x64'}'),
    'macos' => ('sherpa_onnx_macos', 'macos'),
    _ => (null, null),
  };
  if (pkg == null) return null;
  final uri = await Isolate.resolvePackageUri(Uri.parse('package:$pkg/'));
  if (uri == null) return null;
  return Directory.fromUri(uri.resolve('../$sub/')).path.replaceAll(RegExp(r'[\\/]$'), '');
}

bool get _isArm => Abi.current() == Abi.linuxArm64;

Future<void> _downloadModel(File model) async {
  stdout.writeln('Downloading the Vietnamese Piper voice (63MB) …');
  await model.parent.create(recursive: true);
  final part = File('${model.path}.part');
  final client = HttpClient();
  try {
    final res = await (await client.getUrl(Uri.parse(_modelUrl))).close();
    if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
    await res.pipe(part.openWrite());
    if (part.lengthSync() != _modelBytes) throw const FormatException('incomplete download');
    part.renameSync(model.path);
    stdout.writeln('Voice saved to ${model.path}');
  } finally {
    client.close();
    if (part.existsSync()) part.deleteSync();
  }
}

/// Same trick as the app (lib/services/piper/piper_common.dart).
const _cuteFactor = 1.2;

List<int> _piperWav(String text, bool slow, bool cute) {
  final rate = cute ? _cuteFactor : 1.0;
  final audio = _piper!.generate(text: text, speed: (slow ? 0.65 : 0.9) / rate);
  final pcm = BytesBuilder();
  for (final s in audio.samples) {
    final v = (s.clamp(-1.0, 1.0) * 32767).round() & 0xFFFF;
    pcm.add([v & 255, v >> 8]);
  }
  final data = pcm.takeBytes();
  return _wavHeader(data.length, (audio.sampleRate * rate).round()) + data;
}

/// Header of a 16-bit mono PCM WAV with [dataLen] bytes of samples.
List<int> _wavHeader(int dataLen, int rate) {
  final b = BytesBuilder();
  void u32(int v) => b.add([v & 255, (v >> 8) & 255, (v >> 16) & 255, (v >> 24) & 255]);
  void u16(int v) => b.add([v & 255, (v >> 8) & 255]);
  b.add(ascii.encode('RIFF'));
  u32(36 + dataLen);
  b.add(ascii.encode('WAVEfmt '));
  u32(16);
  u16(1);
  u16(1);
  u32(rate);
  u32(rate * 2);
  u16(2);
  u16(16);
  b.add(ascii.encode('data'));
  u32(dataLen);
  return b.takeBytes();
}

// ---------------------------------------------------------------- google

final _voices = {
  'vi': ('vi-VN', _env['VOICE_VI'] ?? 'vi-VN-Wavenet-A'),
  'en': ('en-US', _env['VOICE_EN'] ?? 'en-US-Wavenet-F'),
};

Future<List<int>> _google(String text, String lang, bool slow, bool cute) async {
  final (code, name) = _voices[lang]!;
  final client = HttpClient();
  try {
    final uri = Uri.https('texttospeech.googleapis.com', '/v1/text:synthesize', {'key': _apiKey});
    final req = await client.postUrl(uri);
    req.headers.contentType = ContentType.json;
    req.write(jsonEncode({
      'input': {'text': text},
      'voice': {'languageCode': code, 'name': name},
      'audioConfig': {'audioEncoding': 'MP3', 'speakingRate': slow ? 0.65 : 0.9, 'pitch': cute ? 6.0 : 1.5},
    }));
    final res = await req.close();
    final body = await res.transform(utf8.decoder).join();
    if (res.statusCode != 200) throw HttpException('Google TTS ${res.statusCode}: $body');
    return base64Decode((jsonDecode(body) as Map)['audioContent'] as String);
  } finally {
    client.close();
  }
}

// ---------------------------------------------------------------- http

Future<void> _handle(HttpRequest req) async {
  final res = req.response;
  res.headers
    ..set('Access-Control-Allow-Origin', '*')
    ..set('Access-Control-Allow-Methods', 'GET, OPTIONS');
  try {
    if (req.method == 'OPTIONS') {
      res.statusCode = HttpStatus.noContent;
    } else if (req.uri.path == '/health') {
      await _vieneuUp();
      res.headers.contentType = ContentType.json;
      res.write(jsonEncode({'engine': _engineName(), 'langs': _langs()}));
    } else if (req.uri.path == '/tts' && req.method == 'GET') {
      final q = req.uri.queryParameters;
      final text = (q['text'] ?? '').trim();
      final lang = q['lang'] == 'en' ? 'en' : 'vi';
      final slow = q['slow'] == '1';
      final cute = q['cute'] == '1';
      if (text.isEmpty || text.length > 500) {
        res.statusCode = HttpStatus.badRequest;
        res.write('text must be 1-500 characters');
      } else {
        await _vieneuUp();
        if (!_langs().contains(lang)) {
          res.statusCode = HttpStatus.notFound;
          res.write('no voice for $lang on this server');
        } else {
          final (audio, type) = await _speech(text, lang, slow, cute, who: _visitor(req));
          res.headers
            ..contentType = type == 'mp3' ? ContentType('audio', 'mpeg') : ContentType('audio', 'wav')
            ..set('Cache-Control', 'public, max-age=31536000, immutable');
          res.add(audio);
        }
      }
    } else if ((req.method == 'GET' || req.method == 'HEAD') && req.uri.path.startsWith('/voice/') && _voiceDir.existsSync()) {
      await _serveFile(req, _voiceDir.absolute.path, req.uri.pathSegments.skip(1).toList(), spa: false);
    } else if (req.method == 'GET' || req.method == 'HEAD') {
      await _serveWeb(req);
    } else {
      res.statusCode = HttpStatus.methodNotAllowed;
    }
  } on _Limited {
    res.statusCode = HttpStatus.tooManyRequests;
  } on _Busy {
    res.statusCode = HttpStatus.serviceUnavailable;
  } catch (e) {
    stderr.writeln('error: $e');
    res.statusCode = HttpStatus.badGateway;
  }
  await res.close();
}

Future<(List<int>, String)> _speech(String text, String lang, bool slow, bool cute, {String? who}) async {
  final engine = _engineName();
  final voice = switch (engine) {
    'vieneu' => cute ? _vieneuCute : _vieneuVoice,
    'google' => _voices[lang]!.$2,
    _ => 'vais1000',
  };
  final ext = engine == 'google' ? 'mp3' : 'wav';
  final key = _hash('$engine|$lang|$slow|${cute ? 'cute|' : ''}$voice|$text');
  final cached = File('${_cacheDir.path}/$key.$ext');
  if (await cached.exists()) return (await cached.readAsBytes(), ext);
  if (_inflight[key] == null) {
    if (who != null && !_allow(who)) throw _Limited();
    if (engine == 'vieneu' && _vieneuWaiting >= _queueMax) throw _Busy();
  }
  return _inflight[key] ??= () async {
    try {
      final file = cached;
      List<int> bytes;
      switch (engine) {
        case 'google':
          bytes = await _google(text, lang, slow, cute);
        case 'vieneu':
          try {
            bytes = await _vieneu(text, slow, cute);
          } catch (e) {
            // VieNeu failed mid-way: answer with Piper this time (not cached
            // under VieNeu's name), and check again before the next sentence.
            stderr.writeln('VieNeu-TTS failed ($e)');
            _vieneuChecked = DateTime(2000);
            if (_piper == null || lang != 'vi') rethrow;
            return (_piperWav(text, slow, cute), 'wav');
          }
        default:
          bytes = _piperWav(text, slow, cute);
      }
      await file.writeAsBytes(bytes, flush: true);
      return (bytes, ext);
    } finally {
      _inflight.remove(key);
    }
  }();
}

// ---------------------------------------------------------------- web app

const _types = {
  'html': 'text/html; charset=utf-8',
  'js': 'text/javascript; charset=utf-8',
  'mjs': 'text/javascript; charset=utf-8',
  'json': 'application/json',
  'wasm': 'application/wasm',
  'css': 'text/css',
  'png': 'image/png',
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'gif': 'image/gif',
  'webp': 'image/webp',
  'svg': 'image/svg+xml',
  'ico': 'image/x-icon',
  'ttf': 'font/ttf',
  'otf': 'font/otf',
  'woff2': 'font/woff2',
  'wav': 'audio/wav',
  'mp3': 'audio/mpeg',
  'mp4': 'video/mp4',
  'webm': 'video/webm',
  'txt': 'text/plain; charset=utf-8',
  'bin': 'application/octet-stream',
  'frag': 'application/octet-stream',
};

Future<void> _serveWeb(HttpRequest req) async {
  final res = req.response;
  final root = _webDir.absolute.path;
  if (!File('$root/index.html').existsSync()) {
    res.statusCode = HttpStatus.notFound;
    res.write('The web app is not built. Run `flutter build web` in the app folder.');
    return;
  }
  await _serveFile(req, root, req.uri.pathSegments, spa: true);
}

/// Serves a file under [root]. [spa]: unknown pages get index.html.
Future<void> _serveFile(HttpRequest req, String root, List<String> path, {required bool spa}) async {
  final res = req.response;
  // Never leave the folder: refuse "..", and separators or drive letters
  // hidden inside a decoded segment ("..%5c" is "..\" on Windows).
  final segs = [for (final s in path) if (s.isNotEmpty && s != '.') s];
  if (segs.any((s) => s.startsWith('..') || s.contains(RegExp(r'[\\/:]')))) {
    res.statusCode = HttpStatus.notFound;
    return;
  }
  var file = File([root, ...segs].join(Platform.pathSeparator));
  if (!spa && (segs.isEmpty || !file.existsSync())) {
    res.statusCode = HttpStatus.notFound;
    return;
  }
  if (segs.isEmpty || !file.existsSync()) {
    // Unknown paths without a file extension are app pages.
    if (segs.isNotEmpty && segs.last.contains('.')) {
      res.statusCode = HttpStatus.notFound;
      return;
    }
    file = File('$root${Platform.pathSeparator}index.html');
  }
  final name = file.path.split(RegExp(r'[\\/]')).last;
  final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';
  res.headers.set('Content-Type', _types[ext] ?? 'application/octet-stream');
  // The app's entry files change with every build; the rest may be cached
  // for a while.
  final entry = name == 'index.html' || name == 'flutter_bootstrap.js' || name == 'main.dart.js' || name == 'version.json' || name == 'info.json';
  // A clip never changes (its name is the hash of its sentence).
  final clip = !spa && (ext == 'mp3' || ext == 'wav');
  res.headers.set('Cache-Control', entry ? 'no-cache' : (clip ? 'public, max-age=31536000, immutable' : 'public, max-age=3600'));
  res.headers.contentLength = await file.length();
  if (req.method == 'HEAD') return;
  await res.addStream(file.openRead());
}

/// 64-bit FNV-1a, hex — a stable cache file name.
String _hash(String s) {
  var h = 0xcbf29ce484222325;
  for (final b in utf8.encode(s)) {
    h ^= b;
    h *= 0x100000001b3;
  }
  String hex(int v) => v.toRadixString(16).padLeft(8, '0');
  return hex(h >>> 32) + hex(h & 0xFFFFFFFF);
}

// ---------------------------------------------------------------- voice pack

/// File name of a sentence's clip. Must match voiceKey in
/// lib/services/voice_pack.dart: two 32-bit FNV-1a hashes (UTF-8 bytes
/// forwards and backwards), 16 hex digits.
String voiceKey(String text) {
  final bytes = utf8.encode(text);
  int fnv(Iterable<int> bs) {
    var h = 0x811c9dc5;
    for (final b in bs) {
      h = (h ^ b) % 4294967296;
      h = (h * 403 + (h % 256) * 16777216) % 4294967296;
    }
    return h;
  }

  String hex(int v) => v.toRadixString(16).padLeft(8, '0');
  return hex(fnv(bytes)) + hex(fnv(bytes.reversed));
}

/// `prerender [texts.json] [--out DIR] [--lang vi|en] [--no-cute] [--only-cute]
///  [--piper] [--limit N]`: reads every sentence once and writes the voice
/// pack. Stop it any time; running it again skips what is done.
Future<int> _prerender(List<String> args) async {
  String? opt(String name) {
    final i = args.indexOf(name);
    return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
  }

  String? textsArg;
  for (var i = 0; i < args.length; i++) {
    if (const {'--out', '--lang', '--limit'}.contains(args[i])) {
      i++;
    } else if (!args[i].startsWith('--')) {
      textsArg ??= args[i];
    }
  }
  final textsPath = textsArg ?? 'voice_texts.json';
  final out = Directory(opt('--out') ?? _voiceDir.path);
  final onlyLang = opt('--lang');
  final limit = int.tryParse(opt('--limit') ?? '');
  final cutes = args.contains('--only-cute') ? [true] : (args.contains('--no-cute') ? [false] : [false, true]);
  final usePiper = args.contains('--piper');

  final f = File(textsPath);
  if (!f.existsSync()) {
    stderr.writeln('Missing $textsPath. List the sentences first, in the app folder (PowerShell):\n'
        "  \$env:VOICE_TEXTS='server/voice_texts.json'; flutter test test/voice_texts_test.dart");
    return 2;
  }
  final j = jsonDecode(await f.readAsString()) as Map<String, dynamic>;

  // VieNeu reads both languages; Piper (for a test run) Vietnamese only.
  await _vieneuUp(force: true);
  final String engine;
  if (_vieneuOk) {
    engine = 'vieneu';
  } else if (usePiper) {
    await _startPiper();
    engine = 'piper';
  } else {
    stderr.writeln('VieNeu-TTS is not running at $_vieneuUrl. Start it first (server/README.md),\n'
        'or add --piper for a test pack with the Piper voice.');
    return 2;
  }
  final langs = [
    for (final l in ['vi', 'en'])
      if ((onlyLang == null || onlyLang == l) && (engine == 'vieneu' || l == 'vi') && j[l] is List) l,
  ];

  final ffmpeg = await _hasFfmpeg();
  final format = ffmpeg ? 'mp3' : 'wav';
  final infoFile = File('${out.path}/info.json');
  Map<String, dynamic> info = {};
  if (infoFile.existsSync()) {
    info = jsonDecode(infoFile.readAsStringSync()) as Map<String, dynamic>;
    if (info['format'] != null && info['format'] != format) {
      stderr.writeln('${out.path} holds ${info['format']} clips; this run would make $format. '
          'Use another --out folder, or ${info['format'] == 'mp3' ? 'install ffmpeg' : 'delete the folder'}.');
      return 2;
    }
    if (info['engine'] != null && info['engine'] != engine) {
      stderr.writeln('Note: ${out.path} was made with ${info['engine']}; adding $engine clips. '
          'Delete the folder to start over with one voice.');
    }
  }
  if (!ffmpeg) stdout.writeln('ffmpeg not found: writing WAV clips (about 10 times bigger than mp3).');

  final variants = <String>{...[for (final v in (info['variants'] as List? ?? const [])) '$v']};
  var made = 0, skipped = 0, failed = 0, bytes = 0;
  final watch = Stopwatch()..start();
  for (final lang in langs) {
    final texts = [for (final t in j[lang] as List) '$t'];
    for (final cute in cutes) {
      final variant = '$lang${cute ? '-be' : ''}';
      final dir = Directory('${out.path}/$variant')..createSync(recursive: true);
      variants.add(variant);
      final todo = [
        for (final t in texts)
          if (!File('${dir.path}/${voiceKey(t)}.$format').existsSync()) t,
      ];
      skipped += texts.length - todo.length;
      final n = limit == null ? todo.length : min(limit, todo.length);
      stdout.writeln('$variant: ${texts.length} sentences, ${todo.length} to read'
          '${n < todo.length ? ' (this run: $n)' : ''} with $engine'
          '${engine == 'vieneu' ? ' (${cute ? _vieneuCute : _vieneuVoice})' : ''}');
      final t0 = watch.elapsed;
      for (var i = 0; i < n; i++) {
        final text = todo[i];
        try {
          final wav = engine == 'vieneu' ? await _vieneu(text, false, cute, rate: 24000) : _piperWav(text, false, cute);
          final file = File('${dir.path}/${voiceKey(text)}.$format');
          final data = ffmpeg ? await _toMp3(wav) : wav;
          await file.writeAsBytes(data, flush: true);
          bytes += data.length;
          made++;
        } catch (e) {
          failed++;
          stderr.writeln('  failed: "$text": $e');
          if (engine == 'vieneu' && !await _vieneuUp(force: true)) {
            stderr.writeln('VieNeu-TTS stopped. Start it again and re-run: finished clips are kept.');
            _writeInfo(infoFile, format, engine, variants, out);
            return 1;
          }
        }
        if ((i + 1) % 25 == 0 || i + 1 == n) {
          final spent = watch.elapsed - t0;
          final left = Duration(milliseconds: spent.inMilliseconds * (n - i - 1) ~/ (i + 1));
          stdout.writeln('  ${i + 1}/$n  (${(bytes / 1048576).toStringAsFixed(1)} MB so far, about ${_dur(left)} left)');
          _writeInfo(infoFile, format, engine, variants, out);
        }
      }
    }
  }
  _writeInfo(infoFile, format, engine, variants, out);
  stdout.writeln('Done: $made new, $skipped already there, $failed failed. '
      'Pack: ${out.absolute.path} (${(_folderSize(out) / 1048576).toStringAsFixed(1)} MB)');
  return failed > 0 && made == 0 ? 1 : 0;
}

void _writeInfo(File f, String format, String engine, Set<String> variants, Directory out) {
  var count = 0;
  for (final v in variants) {
    final d = Directory('${out.path}/$v');
    if (d.existsSync()) count += d.listSync().length;
  }
  f.writeAsStringSync(const JsonEncoder.withIndent(' ').convert({
    'format': format,
    'engine': engine,
    'voices': engine == 'vieneu' ? {'normal': _vieneuVoice, 'cute': _vieneuCute} : {'normal': 'vais1000'},
    'variants': (variants.toList()..sort()),
    'count': count,
    'made': DateTime.now().toIso8601String(),
  }));
}

String _dur(Duration d) => d.inHours > 0 ? '${d.inHours} h ${d.inMinutes % 60} min' : '${d.inMinutes} min';

int _folderSize(Directory d) {
  var n = 0;
  for (final f in d.listSync(recursive: true).whereType<File>()) {
    n += f.lengthSync();
  }
  return n;
}

Future<bool> _hasFfmpeg() async {
  try {
    final r = await Process.run('ffmpeg', ['-version']);
    return r.exitCode == 0;
  } catch (_) {
    return false;
  }
}

/// WAV -> small mono mp3 (speech at 40 kbps sounds clean).
Future<List<int>> _toMp3(List<int> wav) async {
  final p = await Process.start('ffmpeg', ['-hide_banner', '-loglevel', 'error', '-f', 'wav', '-i', 'pipe:0', '-ac', '1', '-ar', '24000', '-b:a', '40k', '-f', 'mp3', 'pipe:1']);
  final out = BytesBuilder(copy: false);
  final done = p.stdout.forEach(out.add);
  final err = p.stderr.transform(utf8.decoder).join();
  p.stdin.add(wav);
  await p.stdin.close();
  await done;
  final code = await p.exitCode;
  if (code != 0) throw ProcessException('ffmpeg', const [], await err, code);
  return out.takeBytes();
}
