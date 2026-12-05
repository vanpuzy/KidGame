import 'package:flutter/foundation.dart';

/// Offline Vietnamese voice: Piper "vais1000 medium" run by sherpa-onnx.
///
/// The phoneme data (~0.7MB) ships in assets/piper/vi; the 63MB voice model
/// is downloaded once, on request, from Hugging Face.
const piperModelUrl = 'https://huggingface.co/csukuangfj/vits-piper-vi_VN-vais1000-medium/'
    'resolve/3d92898cf942406c23330da466a831d3d923c2a2/vi_VN-vais1000-medium.onnx';
const piperModelBytes = 63201425;
const piperModelMb = 63;

/// How much the "giọng bé con" voice is raised: speech is made this much
/// slower, then played this much faster (higher sample rate), so it sounds
/// about 3 semitones higher at the normal speed.
const cuteFactor = 1.2;

enum PiperState { unsupported, notInstalled, downloading, ready, error }

@immutable
class PiperStatus {
  const PiperStatus(this.state, {this.progress = 0, this.message});
  final PiperState state;

  /// 0..1 while downloading.
  final double progress;
  final String? message;
}

abstract class PiperVoiceBase {
  final ValueNotifier<PiperStatus> status = ValueNotifier(const PiperStatus(PiperState.unsupported));

  bool get supported => status.value.state != PiperState.unsupported;
  bool get ready => status.value.state == PiperState.ready;

  Future<void> init();
  Future<void> download();
  void cancelDownload();
  Future<void> remove();

  /// Synthesizes [text] to a WAV file and returns its path (null on failure).
  /// [cute] raises the pitch (a child-like voice) at the same speed.
  Future<String?> synthesize(String text, {bool slow = false, bool cute = false});
}
