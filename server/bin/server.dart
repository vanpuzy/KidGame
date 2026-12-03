// Text-to-speech server for the Bé Thông Minh app.
//
//   GET /tts?text=...&lang=vi|en[&slow=1]   -> audio (wav or mp3)
//   GET /health                             -> engine name
//
// Engines:
//   piper  (default, free) — offline Vietnamese Piper voice "vais1000" run by
//          sherpa-onnx on this machine. The 63MB model is downloaded on first
//          start. Vietnamese only (English requests get 404, and the app then
//          uses the device's English voice).
//   google (if GOOGLE_TTS_API_KEY is set) — Google Cloud Text-to-Speech,
//          Vietnamese and English. Paid beyond Google's free monthly quota.
//
// Every sentence is synthesized once and cached on disk.
//
// Environment:
//   PORT                (default 8080)
//   TTS_CACHE_DIR       (default ./tts_cache)
//   PIPER_DATA          (default ../assets/piper/vi) tokens.txt + espeak-ng-data
//   PIPER_MODEL         (default ./voices/vi_VN-vais1000-medium.onnx)
//   SHERPA_LIB_DIR      folder with the sherpa-onnx native library (auto)
//   GOOGLE_TTS_API_KEY  switch to Google Cloud TTS
//   VOICE_VI / VOICE_EN Google voice names
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';
import 'dart:isolate';

import 'package:sherpa_onnx/sherpa_onnx.dart' as so;

final _env = Platform.environment;
final _cacheDir = Directory(_env['TTS_CACHE_DIR'] ?? 'tts_cache');
final _apiKey = _env['GOOGLE_TTS_API_KEY'] ?? '';
final _engine = _apiKey.isNotEmpty ? 'google' : 'piper';

const _modelUrl = 'https://huggingface.co/csukuangfj/vits-piper-vi_VN-vais1000-medium/'
    'resolve/3d92898cf942406c23330da466a831d3d923c2a2/vi_VN-vais1000-medium.onnx';
const _modelBytes = 63201425;

so.OfflineTts? _piper;
final _inflight = <String, Future<List<int>>>{};

Future<void> main() async {
  await _cacheDir.create(recursive: true);
  if (_engine == 'piper') await _startPiper();
  final port = int.tryParse(_env['PORT'] ?? '') ?? 8080;
  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
  stdout.writeln('TTS server ($_engine) on http://0.0.0.0:$port, cache: ${_cacheDir.absolute.path}');
  await for (final req in server) {
    _handle(req);
  }
}

// ---------------------------------------------------------------- piper

Future<void> _startPiper() async {
  final data = _env['PIPER_DATA'] ?? '../assets/piper/vi';
  final model = File(_env['PIPER_MODEL'] ?? 'voices/vi_VN-vais1000-medium.onnx');
  if (!File('$data/tokens.txt').existsSync()) {
    stderr.writeln('Missing $data/tokens.txt (set PIPER_DATA to the app\'s assets/piper/vi folder)');
    exit(66);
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
  stdout.writeln('Downloading the Vietnamese voice (63MB) …');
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

List<int> _piperWav(String text, bool slow) {
  final audio = _piper!.generate(text: text, speed: slow ? 0.65 : 0.9);
  return _wav(audio.samples, audio.sampleRate);
}

/// 16-bit mono PCM WAV.
List<int> _wav(List<double> samples, int rate) {
  final b = BytesBuilder();
  void u32(int v) => b.add([v & 255, (v >> 8) & 255, (v >> 16) & 255, (v >> 24) & 255]);
  void u16(int v) => b.add([v & 255, (v >> 8) & 255]);
  final dataLen = samples.length * 2;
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
  for (final s in samples) {
    u16((s.clamp(-1.0, 1.0) * 32767).round() & 0xFFFF);
  }
  return b.takeBytes();
}

// ---------------------------------------------------------------- google

final _voices = {
  'vi': ('vi-VN', _env['VOICE_VI'] ?? 'vi-VN-Wavenet-A'),
  'en': ('en-US', _env['VOICE_EN'] ?? 'en-US-Wavenet-F'),
};

Future<List<int>> _google(String text, String lang, bool slow) async {
  final (code, name) = _voices[lang]!;
  final client = HttpClient();
  try {
    final uri = Uri.https('texttospeech.googleapis.com', '/v1/text:synthesize', {'key': _apiKey});
    final req = await client.postUrl(uri);
    req.headers.contentType = ContentType.json;
    req.write(jsonEncode({
      'input': {'text': text},
      'voice': {'languageCode': code, 'name': name},
      'audioConfig': {'audioEncoding': 'MP3', 'speakingRate': slow ? 0.65 : 0.9, 'pitch': 1.5},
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
      res.write(_engine);
    } else if (req.uri.path == '/tts' && req.method == 'GET') {
      final q = req.uri.queryParameters;
      final text = (q['text'] ?? '').trim();
      final lang = q['lang'] == 'en' ? 'en' : 'vi';
      final slow = q['slow'] == '1';
      if (text.isEmpty || text.length > 500) {
        res.statusCode = HttpStatus.badRequest;
        res.write('text must be 1-500 characters');
      } else if (_engine == 'piper' && lang != 'vi') {
        res.statusCode = HttpStatus.notFound;
        res.write('piper engine has Vietnamese only');
      } else {
        final audio = await _speech(text, lang, slow);
        res.headers
          ..contentType = _engine == 'piper' ? ContentType('audio', 'wav') : ContentType('audio', 'mpeg')
          ..set('Cache-Control', 'public, max-age=31536000, immutable');
        res.add(audio);
      }
    } else {
      res.statusCode = HttpStatus.notFound;
    }
  } catch (e) {
    stderr.writeln('error: $e');
    res.statusCode = HttpStatus.badGateway;
  }
  await res.close();
}

Future<List<int>> _speech(String text, String lang, bool slow) {
  final ext = _engine == 'piper' ? 'wav' : 'mp3';
  final key = _hash('$_engine|$lang|$slow|${_voices[lang]!.$2}|$text');
  return _inflight[key] ??= () async {
    try {
      final file = File('${_cacheDir.path}/$key.$ext');
      if (await file.exists()) return await file.readAsBytes();
      final bytes = _engine == 'piper' ? _piperWav(text, slow) : await _google(text, lang, slow);
      await file.writeAsBytes(bytes, flush: true);
      return bytes;
    } finally {
      _inflight.remove(key);
    }
  }();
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
