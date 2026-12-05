import 'dart:async';
import 'dart:convert';
import 'dart:ffi' show DynamicLibrary;
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as so;

import 'piper_common.dart';

/// Android / iOS / desktop: Piper via sherpa-onnx, synthesized on a worker
/// isolate so the UI never stalls.
class PiperVoice extends PiperVoiceBase {
  PiperVoice._();
  static final instance = PiperVoice._();

  static const _assetFiles = [
    'tokens.txt',
    'espeak-ng-data/intonations',
    'espeak-ng-data/phondata',
    'espeak-ng-data/phonindex',
    'espeak-ng-data/phontab',
    'espeak-ng-data/vi_dict',
    'espeak-ng-data/lang/aav/vi',
    'espeak-ng-data/lang/aav/vi-VN-x-central',
    'espeak-ng-data/lang/aav/vi-VN-x-south',
  ];

  Directory? _dir;
  Directory? _cache;
  bool _cancel = false;

  Isolate? _iso;
  SendPort? _send;
  Future<bool>? _starting;
  final _pending = <int, Completer<bool>>{};
  int _nextId = 0;

  File get _model => File('${_dir!.path}/vi_VN-vais1000-medium.onnx');

  /// Folder of the sherpa-onnx native library, for tests on a desktop host
  /// (apps find it on their own).
  @visibleForTesting
  static String? libDir;

  @override
  Future<void> init() async {
    try {
      await initAt(
        Directory('${(await getApplicationSupportDirectory()).path}/piper/vi'),
        Directory('${(await getTemporaryDirectory()).path}/piper_cache'),
      );
    } catch (e) {
      status.value = const PiperStatus(PiperState.unsupported);
    }
  }

  @visibleForTesting
  Future<void> initAt(Directory dir, Directory cache) async {
    _dir = dir;
    _cache = cache;
    await dir.create(recursive: true);
    await cache.create(recursive: true);
    await _copyAssets();
    final ok = await _model.exists() && await _model.length() == piperModelBytes;
    status.value = PiperStatus(ok ? PiperState.ready : PiperState.notInstalled);
    // Load the voice now so the first question is read without delay.
    if (ok) unawaited(_ensureWorker());
  }

  Future<void> _copyAssets() async {
    for (final f in _assetFiles) {
      final data = await rootBundle.load('assets/piper/vi/$f');
      final out = File('${_dir!.path}/$f');
      if (await out.exists() && await out.length() == data.lengthInBytes) continue;
      await out.parent.create(recursive: true);
      await out.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes), flush: true);
    }
  }

  @override
  Future<void> download() async {
    if (_dir == null || status.value.state == PiperState.downloading) return;
    _cancel = false;
    status.value = const PiperStatus(PiperState.downloading);
    final part = File('${_model.path}.part');
    final client = HttpClient();
    try {
      final res = await (await client.getUrl(Uri.parse(piperModelUrl))).close();
      if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
      final total = res.contentLength > 0 ? res.contentLength : piperModelBytes;
      final sink = part.openWrite();
      var got = 0;
      var shown = 0.0;
      try {
        await for (final chunk in res) {
          if (_cancel) throw const _Cancelled();
          sink.add(chunk);
          got += chunk.length;
          final p = got / total;
          if (p - shown >= 0.01) {
            shown = p;
            status.value = PiperStatus(PiperState.downloading, progress: p);
          }
        }
      } finally {
        await sink.close();
      }
      if (await part.length() != piperModelBytes) throw const FormatException('Tệp tải về không đủ dung lượng');
      await part.rename(_model.path);
      status.value = const PiperStatus(PiperState.ready);
      await _ensureWorker();
    } on _Cancelled {
      status.value = const PiperStatus(PiperState.notInstalled);
    } catch (e) {
      status.value = PiperStatus(PiperState.error, message: '$e');
    } finally {
      client.close(force: true);
      if (await part.exists()) await part.delete();
    }
  }

  @override
  void cancelDownload() => _cancel = true;

  @override
  Future<void> remove() async {
    _stopWorker();
    try {
      if (await _model.exists()) await _model.delete();
      if (_cache != null && await _cache!.exists()) await _cache!.delete(recursive: true);
      await _cache?.create(recursive: true);
    } catch (_) {}
    status.value = const PiperStatus(PiperState.notInstalled);
  }

  @override
  Future<String?> synthesize(String text, {bool slow = false, bool cute = false}) async {
    if (!ready || text.trim().isEmpty) return null;
    final out = File('${_cache!.path}/${_hash('$slow|${cute ? 'cute|' : ''}$text')}.wav');
    if (await out.exists()) return out.path;
    if (!await _ensureWorker()) return null;
    final id = _nextId++;
    final done = Completer<bool>();
    _pending[id] = done;
    final rate = cute ? cuteFactor : 1.0;
    _send!.send((id, text, (slow ? 0.65 : 0.9) / rate, rate, out.path));
    final ok = await done.future.timeout(const Duration(seconds: 30), onTimeout: () => false);
    _pending.remove(id);
    return ok ? out.path : null;
  }

  Future<bool> _ensureWorker() {
    if (_send != null) return Future.value(true);
    return _starting ??= () async {
      final rx = ReceivePort();
      final first = Completer<Object?>();
      rx.listen((m) {
        if (!first.isCompleted) {
          first.complete(m);
        } else if (m is (int, bool)) {
          _pending[m.$1]?.complete(m.$2);
        }
      });
      _iso = await Isolate.spawn(_worker, (rx.sendPort, _model.path, _dir!.path, libDir));
      final m = await first.future;
      _starting = null;
      if (m is SendPort) {
        _send = m;
        return true;
      }
      rx.close();
      _stopWorker();
      status.value = PiperStatus(PiperState.error, message: '$m');
      return false;
    }();
  }

  void _stopWorker() {
    _iso?.kill(priority: Isolate.immediate);
    _iso = null;
    _send = null;
    for (final c in _pending.values) {
      if (!c.isCompleted) c.complete(false);
    }
    _pending.clear();
  }
}

class _Cancelled implements Exception {
  const _Cancelled();
}

void _worker((SendPort, String, String, String?) args) {
  final (reply, model, dir, lib) = args;
  final so.OfflineTts tts;
  try {
    // Windows may hold an older onnxruntime.dll in System32: load ours first.
    if (lib != null && Platform.isWindows) DynamicLibrary.open('$lib/onnxruntime.dll');
    so.initBindings(lib);
    tts = so.OfflineTts(so.OfflineTtsConfig(
      model: so.OfflineTtsModelConfig(
        vits: so.OfflineTtsVitsModelConfig(
          model: model,
          tokens: '$dir/tokens.txt',
          dataDir: '$dir/espeak-ng-data',
        ),
        numThreads: 2,
        debug: false,
      ),
    ));
  } catch (e) {
    reply.send('Không mở được giọng đọc: $e');
    return;
  }
  final rx = ReceivePort();
  reply.send(rx.sendPort);
  rx.listen((m) {
    final (id, text, speed, rate, out) = m as (int, String, double, double, String);
    try {
      final audio = tts.generate(text: text, speed: speed);
      final ok = audio.samples.isNotEmpty &&
          so.writeWave(filename: out, samples: audio.samples, sampleRate: (audio.sampleRate * rate).round());
      reply.send((id, ok));
    } catch (_) {
      reply.send((id, false));
    }
  });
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
