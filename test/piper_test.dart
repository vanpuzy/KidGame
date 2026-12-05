// Runs the real offline Vietnamese voice on a Windows host.
//
// Needs the 63MB voice model; skipped unless PIPER_MODEL points to
// vi_VN-vais1000-medium.onnx, e.g.
//   $env:PIPER_MODEL = "C:\path\vi_VN-vais1000-medium.onnx"; flutter test test/piper_test.dart
import 'dart:io';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:game_kid/services/piper/piper_common.dart';
import 'package:game_kid/services/piper/piper_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final model = Platform.environment['PIPER_MODEL'];

  test('Piper reads Vietnamese to a WAV file', () async {
    final cfg = jsonDecode(File('.dart_tool/package_config.json').readAsStringSync()) as Map;
    final pkg = (cfg['packages'] as List).firstWhere((p) => p['name'] == 'sherpa_onnx_windows')['rootUri'] as String;
    PiperVoice.libDir = '${Directory.fromUri(Uri.parse(pkg)).path}/windows';

    final tmp = await Directory.systemTemp.createTemp('piper_test');
    addTearDown(() => tmp.delete(recursive: true));
    final dir = Directory('${tmp.path}/vi');
    await dir.create();
    await File(model!).copy('${dir.path}/vi_VN-vais1000-medium.onnx');

    final p = PiperVoice.instance;
    await p.initAt(dir, Directory('${tmp.path}/cache'));
    expect(p.status.value.state, PiperState.ready);
    expect(File('${dir.path}/espeak-ng-data/vi_dict').existsSync(), isTrue);

    final sw = Stopwatch()..start();
    final wav = await p.synthesize('Con vật nào kêu meo meo? Bé hãy đếm xem có 7 quả táo.');
    final first = sw.elapsedMilliseconds;
    expect(wav, isNotNull);
    final bytes = File(wav!).lengthSync();
    // 22.05kHz 16-bit mono: a few seconds of speech is well over 50KB.
    expect(bytes, greaterThan(50000));

    sw.reset();
    expect(await p.synthesize('Con vật nào kêu meo meo? Bé hãy đếm xem có 7 quả táo.'), wav);
    final cached = sw.elapsedMilliseconds;
    final slow = await p.synthesize('Con vật nào kêu meo meo? Bé hãy đếm xem có 7 quả táo.', slow: true);
    expect(File(slow!).lengthSync(), greaterThan(bytes));
    // ignore: avoid_print
    print('wav ${bytes}B, first ${first}ms (incl. model load), cached ${cached}ms');

    await p.remove();
    expect(p.status.value.state, PiperState.notInstalled);
  }, skip: model == null || !Platform.isWindows ? 'set PIPER_MODEL to run' : false, timeout: const Timeout(Duration(minutes: 2)));
}
