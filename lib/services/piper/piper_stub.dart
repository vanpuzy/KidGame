import 'piper_common.dart';

/// Web: no offline voice (the browser's own voice or the TTS server is used).
class PiperVoice extends PiperVoiceBase {
  PiperVoice._();
  static final instance = PiperVoice._();

  @override
  Future<void> init() async {}
  @override
  Future<void> download() async {}
  @override
  void cancelDownload() {}
  @override
  Future<void> remove() async {}
  @override
  Future<String?> synthesize(String text, {bool slow = false, bool cute = false}) async => null;
}
