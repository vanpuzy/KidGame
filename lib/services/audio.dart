import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../models/game.dart';
import '../models/question.dart';
import '../widgets/glyph.dart';
import 'piper/piper.dart';

/// Voice (text-to-speech) and sound effects.
///
/// Vietnamese speech, best first:
///  1. the offline Piper voice, once downloaded (Android, iOS, desktop);
///  2. a TTS server, if built with `--dart-define=TTS_SERVER=https://...`
///     (see server/README.md);
///  3. the device's own voice — skipped when the device has no voice for the
///     language, so an English voice never mangles Vietnamese text.
class Audio {
  Audio._();
  static final instance = Audio._();

  static const serverUrl = String.fromEnvironment('TTS_SERVER');

  late final FlutterTts _tts = FlutterTts();
  late final AudioPlayer _voice = AudioPlayer();
  late final AudioPlayer _sfx = AudioPlayer();

  Lang lang = Lang.vi;
  bool voiceOn = true;
  bool sfxOn = true;
  final Set<Lang> _deviceVoices = {};
  bool _voicesChecked = false;

  bool get usesServer => serverUrl.isNotEmpty;
  PiperVoice get piper => PiperVoice.instance;

  /// Bumped by every say/stop so a slow synthesis never plays late.
  int _seq = 0;

  /// True while a voice line is being read: the buddy character moves its
  /// mouth. When there is no voice it still "talks" for about as long as the
  /// line would take, so the cartoon keeps working with the sound off.
  final ValueNotifier<bool> speaking = ValueNotifier(false);
  Timer? _talkTimer;

  void _talkFor(String text, {bool slow = false}) {
    _talkTimer?.cancel();
    speaking.value = true;
    // ~14 characters a second, a little slower for the turtle button.
    final ms = (text.length * (slow ? 110 : 72)).clamp(900, 14000);
    _talkTimer = Timer(Duration(milliseconds: ms), _quiet);
  }

  void _quiet() {
    _talkTimer?.cancel();
    speaking.value = false;
  }

  bool _hooked = false;
  void _hook() {
    if (_hooked) return;
    _hooked = true;
    try {
      _tts.setStartHandler(() => speaking.value = true);
      _tts.setCompletionHandler(_quiet);
      _tts.setCancelHandler(_quiet);
      _tts.setErrorHandler((_) => _quiet());
    } catch (_) {}
    _voice.onPlayerStateChanged.listen((st) {
      // [stop] quiets the buddy itself; a late "stopped" event must not cut
      // off the next line.
      if (st == PlayerState.playing) {
        _talkTimer?.cancel();
        speaking.value = true;
      } else if (st == PlayerState.completed) {
        _quiet();
      }
    });
  }

  /// Whether this device has a voice for [l] (best effort).
  bool hasDeviceVoice(Lang l) => !_voicesChecked || _deviceVoices.contains(l);

  Future<void> init() async {
    _hook();
    try {
      await _tts.awaitSpeakCompletion(false);
    } catch (_) {}
    await refreshVoices();
    if (!kIsWeb) await piper.init();
  }

  Future<void> refreshVoices() async {
    try {
      final voices = await _tts.getVoices;
      if (voices is List && voices.isNotEmpty) {
        _deviceVoices.clear();
        for (final v in voices) {
          if (v is! Map) continue;
          final loc = (v['locale'] ?? v['lang'] ?? v['name'] ?? '').toString().toLowerCase();
          if (loc.startsWith('vi')) _deviceVoices.add(Lang.vi);
          if (loc.startsWith('en')) _deviceVoices.add(Lang.en);
        }
        _voicesChecked = true;
      }
    } catch (_) {}
  }

  Future<void> say(String text, {bool slow = false}) async {
    final t = normalizeSpeech(text, lang);
    if (t.isEmpty) return;
    if (!voiceOn) {
      _talkFor(t, slow: slow);
      return;
    }
    _hook();
    await stop();
    final seq = _seq;
    // The estimate keeps the mouth moving until the real voice reports in
    // (and is the whole animation when no voice can be played).
    _talkFor(t, slow: slow);
    if (lang == Lang.vi && piper.ready) {
      final path = await piper.synthesize(t, slow: slow);
      if (seq != _seq) return;
      if (path != null) {
        try {
          await _voice.play(DeviceFileSource(path));
          return;
        } catch (_) {}
      }
    }
    // The free Piper server is Vietnamese-only; English prefers the device voice.
    if (usesServer && (lang == Lang.vi || !hasDeviceVoice(lang))) {
      try {
        final uri = Uri.parse('$serverUrl/tts').replace(queryParameters: {
          'text': t,
          'lang': lang.name,
          if (slow) 'slow': '1',
        });
        await _voice.play(UrlSource(uri.toString()));
        return;
      } catch (_) {
        // Fall back to the device voice.
      }
    }
    // No voice for this language: stay quiet rather than read it wrongly.
    if (!hasDeviceVoice(lang)) return;
    // The device voice reports its own end; keep a generous safety net.
    _talkTimer?.cancel();
    _talkTimer = Timer(Duration(milliseconds: min(20000, 2000 + t.length * 150)), _quiet);
    try {
      await _tts.setLanguage(lang == Lang.en ? 'en-US' : 'vi-VN');
      await _tts.setSpeechRate(kIsWeb ? (slow ? 0.6 : 0.9) : (slow ? 0.3 : 0.45));
      await _tts.setPitch(1.1);
      await _tts.speak(t);
    } catch (_) {}
  }

  /// Reads a tapped option/chip (picture names, words, numbers).
  Future<void> sayToken(String token) => say(speakableToken(token, lang));

  Future<void> stop() async {
    _seq++;
    _quiet();
    try {
      await _tts.stop();
    } catch (_) {}
    try {
      await _voice.stop();
    } catch (_) {}
  }

  /// correct · wrong · star · complete · tap
  Future<void> sfx(String name) async {
    if (!sfxOn) return;
    try {
      await _sfx.stop();
      await _sfx.play(AssetSource('sfx/$name.wav'), volume: 0.7);
    } catch (_) {}
  }
}

/// What to read for a question: its speech/prompt plus any readable text in
/// the picture area (statements, number sequences).
String questionSpeech(Question q) {
  final base = q.speech ?? q.prompt;
  final stim = switch (q) {
    ChoiceQuestion(:final stimulus) => stimulus,
    FillBlankQuestion() => null,
    ArrangeQuestion() => null,
    SelectQuestion(:final stimulus) => stimulus,
    _ => null,
  };
  if (q.speech != null || stim == null || Glyph.isToken(stim) || stim.startsWith('flash~')) return base;
  final readable = stim.replaceAll(_emojiRe, '').replaceAll('❓', '').trim();
  if (!RegExp(r'[0-9A-Za-zÀ-ỹ]').hasMatch(readable)) return base;
  return '$base. $stim';
}

final _emojiRe = RegExp(
  r'[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{2B00}-\u{2BFF}\u{FE0F}\u{200D}\u{2300}-\u{23FF}\u{25A0}-\u{25FF}\u{1F1E6}-\u{1F1FF}\u{20E3}]',
  unicode: true,
);

/// Turns symbols into words so the voice reads them properly.
String normalizeSpeech(String text, Lang lang) {
  final en = lang == Lang.en;
  var t = text;
  t = t.replaceAll('❓', en ? ' what ' : ' mấy ');
  t = t.replaceAll(_emojiRe, ' ');
  t = t.replaceAllMapped(RegExp(r'(\d+)k\b'), (m) => en ? '${m[1]} thousand' : '${m[1]} nghìn');
  t = t.replaceAllMapped(RegExp(r'(\d)\s*-\s*(\d)'), (m) => '${m[1]} ${en ? 'minus' : 'trừ'} ${m[2]}');
  t = t.replaceAll(' - ', ', ');
  t = t.replaceAll('→', ', ');
  t = t.replaceAll('−', en ? ' minus ' : ' trừ ');
  t = t.replaceAll('+', en ? ' plus ' : ' cộng ');
  t = t.replaceAll('×', en ? ' times ' : ' nhân ');
  t = t.replaceAll('>', en ? ' greater than ' : ' lớn hơn ');
  t = t.replaceAll('<', en ? ' less than ' : ' bé hơn ');
  t = t.replaceAll('=', en ? ' equals ' : ' bằng ');
  t = t.replaceAllMapped(RegExp(r'(^|[\s,])\?'), (m) => '${m[1]}${en ? 'what' : 'mấy'}');
  t = t.replaceAll(RegExp(r'[_|“”"]'), ' ');
  t = t.replaceAll('\n', '. ');
  t = t.replaceAll(RegExp(r'\s+'), ' ').trim();
  return t;
}
