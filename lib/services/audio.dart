import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;

import '../models/game.dart';
import '../models/question.dart';
import '../widgets/glyph.dart';
import 'piper/piper.dart';
import 'voice_pack.dart';

/// Voice (text-to-speech) and sound effects.
///
/// Speech, best first:
///  1. a ready-made clip from the voice pack ([VoicePack]: read ahead by
///     VieNeu on the home server, kept on the phone);
///  2. the home server, when it has a natural voice (VieNeu);
///  3. the offline Piper voice, once downloaded (Android, iOS, desktop);
///  4. a Piper-only home server (server/README.md);
///  5. the device's own voice — skipped when the device has no voice for the
///     language, so an English voice never mangles Vietnamese text.
class Audio {
  Audio._();
  static final instance = Audio._();

  static const serverUrl = String.fromEnvironment('TTS_SERVER');

  late final FlutterTts _tts = FlutterTts();
  late final AudioPlayer _voice = AudioPlayer();
  late final AudioPlayer _sfx = AudioPlayer();

  /// Longer jingles (intro, fanfare) play beside the short effects.
  late final AudioPlayer _jingle = AudioPlayer();
  late final AudioPlayer _music = AudioPlayer();

  Lang lang = Lang.vi;
  bool voiceOn = true;
  bool sfxOn = true;

  /// Background music (assets/music, tool/gen_music.py). It needs the sound
  /// effects on too, so one switch can make the app quiet.
  bool musicOn = true;

  /// "Giọng bé con": a higher, child-like voice.
  bool cuteVoice = true;
  final Set<Lang> _deviceVoices = {};
  bool _voicesChecked = false;

  /// The home voice server in use (server/README.md): [serverUrl], the
  /// address set in the profile, the server this web app was opened from, or
  /// one running on this computer. Empty when none answers.
  String _server = '';
  String get server => _server;

  /// What that server reads: its engine ('vieneu', 'piper', 'google') and
  /// languages.
  String _serverEngine = '';
  String get serverEngine => _serverEngine;
  final Set<Lang> _serverLangs = {};

  bool get usesServer => _server.isNotEmpty && _serverLangs.isNotEmpty;
  bool serverReads(Lang l) => _server.isNotEmpty && _serverLangs.contains(l);

  /// A natural voice (VieNeu, Google): better than the app's own Piper.
  bool get _serverIsBest => _serverEngine == 'vieneu' || _serverEngine == 'google';

  /// Address `dart run bin/server.dart` listens on (server/README.md).
  static const localServer = 'http://localhost:8080';

  /// Server address typed in the profile (for the phone app on home Wi-Fi).
  String customServer = '';

  /// Finds a voice server: the configured ones first, then the server that
  /// served this web page, then one on this computer.
  Future<void> findServer() async {
    final candidates = <String>[
      if (serverUrl.isNotEmpty) serverUrl,
      if (customServer.isNotEmpty) customServer,
      if (kIsWeb && Uri.base.scheme.startsWith('http')) Uri.base.origin,
      if (kIsWeb && (Uri.base.host == 'localhost' || Uri.base.host == '127.0.0.1')) localServer,
      if (!kIsWeb) localServer,
    ];
    var found = false;
    for (final c in candidates) {
      if (await _tryServer(normalizeServer(c))) {
        found = true;
        break;
      }
    }
    if (!found) {
      _server = '';
      _serverEngine = '';
      _serverLangs.clear();
      voicesChanged.value++;
    }
    // The voice pack may be on that server, on the static host of this web
    // app, or at an address given in the profile / at build time.
    await pack.find([
      if (VoicePack.builtIn.isNotEmpty) VoicePack.builtIn,
      if (customServer.isNotEmpty) normalizeServer(customServer),
      if (kIsWeb && Uri.base.scheme.startsWith('http')) Uri.base.resolve('./').toString(),
      if (_server.isNotEmpty) _server,
    ]);
    voicesChanged.value++;
  }

  VoicePack get pack => VoicePack.instance;

  /// "192.168.1.10" -> "http://192.168.1.10:8080".
  static String normalizeServer(String s) {
    var t = s.trim().replaceAll(RegExp(r'/+$'), '');
    if (t.isEmpty) return t;
    if (!t.contains('://')) t = 'http://$t';
    final u = Uri.tryParse(t);
    if (u != null && !u.hasPort && u.scheme == 'http' && u.host.isNotEmpty) t = '$t:8080';
    return t;
  }

  Future<bool> _tryServer(String base) async {
    if (base.isEmpty) return false;
    try {
      final r = await http.get(Uri.parse('$base/health')).timeout(const Duration(seconds: 3));
      if (r.statusCode != 200) return false;
      // Older servers answer with the engine name only.
      var engine = r.body.trim();
      var langs = engine == 'google' ? ['vi', 'en'] : ['vi'];
      if (engine.startsWith('{')) {
        final j = jsonDecode(engine) as Map<String, dynamic>;
        engine = '${j['engine']}';
        langs = [for (final l in (j['langs'] as List? ?? const [])) '$l'];
      } else if (!RegExp(r'^[a-z]+$').hasMatch(engine)) {
        return false; // some other web page
      }
      _server = base;
      _serverEngine = engine;
      _serverLangs
        ..clear()
        ..addAll([for (final l in Lang.values) if (langs.contains(l.name)) l]);
      voicesChanged.value++;
      return _serverLangs.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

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
    // The music steps back while the buddy talks.
    speaking.addListener(_duck);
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
    unawaited(findServer());
    await refreshVoices();
    if (!kIsWeb) await piper.init();
  }

  /// Web only: the best browser voice per language, picked by name, because
  /// the browser's default for "vi-VN" may be missing or poor.
  final Map<Lang, Map<String, String>> _webVoice = {};

  /// Bumped when the voice list changes, so screens can update their hints.
  final ValueNotifier<int> voicesChanged = ValueNotifier(0);

  Future<void> refreshVoices() async {
    // Browsers load their voice list in the background: the first call
    // usually returns nothing. Wait for it instead of assuming a Vietnamese
    // voice exists (that let an English voice read Vietnamese text).
    for (var i = 0; i < (kIsWeb ? 20 : 1); i++) {
      if (i > 0) await Future.delayed(const Duration(milliseconds: 250));
      try {
        final voices = await _tts.getVoices;
        if (voices is List && voices.isNotEmpty) {
          _readVoices(voices);
          return;
        }
      } catch (_) {
        break;
      }
    }
    // A browser with no voices at all cannot speak; don't pretend it can.
    if (kIsWeb) {
      _deviceVoices.clear();
      _voicesChecked = true;
      voicesChanged.value++;
    }
  }

  /// Languages whose best device voice is a natural / enhanced one.
  final Set<Lang> _goodVoice = {};

  void _readVoices(List voices) {
    _deviceVoices.clear();
    _webVoice.clear();
    _goodVoice.clear();
    final score = <Lang, int>{};
    for (final v in voices) {
      if (v is! Map) continue;
      final loc = (v['locale'] ?? v['lang'] ?? '').toString();
      final name = (v['name'] ?? '').toString();
      final l = loc.toLowerCase().startsWith('vi')
          ? Lang.vi
          : loc.toLowerCase().startsWith('en')
              ? Lang.en
              : null;
      if (l == null) continue;
      _deviceVoices.add(l);
      // Natural/online voices (Edge, Chrome's Google voices) and the
      // iPhone's downloadable "Enhanced"/"Premium" voices sound far better
      // than the basic ones.
      final n = name.toLowerCase();
      final q = (v['quality'] ?? '').toString().toLowerCase();
      final good = n.contains('natural') || q.contains('enhanced') || q.contains('premium') || n.contains('enhanced') || n.contains('premium');
      final s = (good ? 4 : 0) +
          (n.contains('online') || n.contains('google') ? 2 : 0) +
          (loc.toLowerCase().replaceAll('_', '-') == (l == Lang.vi ? 'vi-vn' : 'en-us') ? 1 : 0);
      if (s > (score[l] ?? -1)) {
        score[l] = s;
        _webVoice[l] = {
          'name': name,
          'locale': loc,
          // iOS: the basic and the enhanced "Linh" share a name.
          if (v['identifier'] != null) 'identifier': '${v['identifier']}',
        };
        if (good) {
          _goodVoice.add(l);
        } else {
          _goodVoice.remove(l);
        }
      }
    }
    _voicesChecked = true;
    voicesChanged.value++;
  }

  Future<void> say(String text, {bool slow = false}) => sayParts([text], slow: slow);

  /// Reads [parts] one after another. Each part is looked up on its own, so a
  /// sentence with the child's name in it does not keep the rest from using
  /// ready-made clips.
  Future<void> sayParts(List<String> parts, {bool slow = false}) async {
    final ts = [for (final p in parts) normalizeSpeech(p, lang)]..removeWhere((t) => t.isEmpty);
    if (ts.isEmpty) return;
    final all = ts.join(' ');
    if (!voiceOn) {
      _talkFor(all, slow: slow);
      return;
    }
    _hook();
    await stop();
    final seq = _seq;
    // The estimate keeps the mouth moving until the real voice reports in
    // (and is the whole animation when no voice can be played).
    _talkFor(all, slow: slow);
    final clips = <(Source, double)>[];
    for (final t in ts) {
      final c = await _clip(t, slow);
      if (seq != _seq) return;
      if (c == null) {
        clips.clear();
        break;
      }
      clips.add(c);
    }
    if (clips.isNotEmpty && await _playAll(clips, seq)) return;
    if (seq != _seq) return;
    await _sayDevice(all, slow, seq);
  }

  /// Audio for one part, best voice first; null when only the device voice
  /// is left. The number is the playback rate (clips are read at normal
  /// speed; the turtle button plays them slower).
  Future<(Source, double)?> _clip(String t, bool slow) async {
    try {
      final c = await pack.source(t, lang, cuteVoice);
      if (c != null) return (c, slow ? 0.8 : 1.0);
    } catch (_) {}
    // A natural voice on the home server beats the app's own Piper.
    if (_serverIsBest && serverReads(lang)) return (_serverSource(t, slow), 1.0);
    // A natural browser voice (Edge) or an iPhone "Enhanced" voice sounds
    // better than Piper: use the device voice.
    if (_goodVoice.contains(lang)) return null;
    if (lang == Lang.vi && piper.ready) {
      final path = await piper.synthesize(t, slow: slow, cute: cuteVoice);
      if (path != null) return (DeviceFileSource(path), 1.0);
    }
    // A Piper-only server is Vietnamese-only; English prefers the device voice.
    if (serverReads(lang) && (lang == Lang.vi || !hasDeviceVoice(lang))) return (_serverSource(t, slow), 1.0);
    return null;
  }

  Source _serverSource(String t, bool slow) => UrlSource(Uri.parse('$_server/tts').replace(queryParameters: {
        'text': t,
        'lang': lang.name,
        if (slow) 'slow': '1',
        if (cuteVoice) 'cute': '1',
      }).toString());

  Future<bool> _playAll(List<(Source, double)> clips, int seq) async {
    for (var i = 0; i < clips.length; i++) {
      if (seq != _seq) return true;
      final (src, rate) = clips[i];
      final done = _voice.onPlayerComplete.first;
      try {
        await _voice.setPlaybackRate(rate);
        await _voice.play(src);
        if (rate != 1.0) await _voice.setPlaybackRate(rate);
      } catch (_) {
        // The first part failing: let the device voice read it all.
        return i > 0;
      }
      if (i + 1 < clips.length) {
        await done.timeout(const Duration(seconds: 30), onTimeout: () {});
      }
    }
    return true;
  }

  Future<void> _sayDevice(String t, bool slow, int seq) async {
    if (kIsWeb && !_voicesChecked) await refreshVoices();
    if (seq != _seq) return;
    // No voice for this language: stay quiet rather than read it wrongly.
    if (!hasDeviceVoice(lang)) return;
    // The device voice reports its own end; keep a generous safety net.
    _talkTimer?.cancel();
    _talkTimer = Timer(Duration(milliseconds: min(20000, 2000 + t.length * 150)), _quiet);
    try {
      // The browser and iOS may default to a basic voice even when a better
      // one is installed: pick it by name.
      final ios = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
      final voice = kIsWeb || ios ? _webVoice[lang] : null;
      if (voice != null) {
        // Sets the language too; otherwise the browser could keep the
        // previous (English) voice.
        await _tts.setVoice(voice);
      } else {
        await _tts.setLanguage(lang == Lang.en ? 'en-US' : 'vi-VN');
      }
      await _tts.setSpeechRate(kIsWeb ? (slow ? 0.6 : 0.9) : (slow ? 0.3 : 0.45));
      // A strong pitch shift makes a phone voice sound strained.
      await _tts.setPitch(cuteVoice ? (kIsWeb ? 1.45 : 1.2) : (kIsWeb ? 1.1 : 1.0));
      await _tts.speak(t);
    } catch (_) {}
  }

  /// Fetches the ready-made clips a lesson will need, in the background.
  void prefetch(Iterable<Question> questions) {
    if (!pack.available || !voiceOn) return;
    final texts = {
      for (final q in questions)
        for (final t in speechTexts(q, lang)) normalizeSpeech(t, lang),
    };
    unawaited(pack.prefetch(texts, lang, cuteVoice));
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

  /// correct · correct2 · correct3 · wrong · star · tap · pop · boing ·
  /// whoosh (short effects), intro · complete · combo · chest (jingles).
  Future<void> sfx(String name) async {
    if (!sfxOn) return;
    final long = const {'intro', 'complete', 'combo', 'chest'}.contains(name);
    final p = long ? _jingle : _sfx;
    try {
      await p.stop();
      await p.play(AssetSource('sfx/$name.wav'), volume: long ? 0.8 : 0.7);
    } catch (_) {}
  }

  static final _rng = Random();

  /// One of the "right answer" jingles, so it does not get boring.
  Future<void> sfxCorrect() => sfx(const ['correct', 'correct2', 'correct3'][_rng.nextInt(3)]);

  // ---------------------------------------------------------------- music

  static const _musicVolume = 0.22;
  static const _duckedVolume = 0.05;

  /// The tune the screen asks for ('home', 'lesson'), and the one playing.
  String? _track;
  String? _playing;

  /// Asks for a background tune; null for silence.
  Future<void> music(String? name) async {
    _track = name;
    await _applyMusic();
  }

  /// Settings changed: start or stop the music to match.
  Future<void> refreshMusic() => _applyMusic();

  Future<void> _applyMusic() async {
    final want = musicOn && sfxOn ? _track : null;
    if (want == _playing) return;
    try {
      if (want == null) {
        _playing = null;
        await _music.stop();
        return;
      }
      _playing = want;
      await _music.setReleaseMode(ReleaseMode.loop);
      await _music.play(AssetSource('music/$want.wav'), volume: speaking.value ? _duckedVolume : _musicVolume);
    } catch (_) {
      // Browsers refuse to play before the first tap: [unlock] tries again.
      _playing = null;
    }
  }

  // ---------------------------------------------------------------- songs

  late final AudioPlayer _song = AudioPlayer();

  /// Sings a stage song (assets/songs, tool/gen_songs.py) once, with the
  /// background music off. False when it could not start (sound off, or the
  /// browser waits for a tap).
  Future<bool> playSong(String asset) async {
    if (!sfxOn) return false;
    await music(null);
    try {
      await _song.stop();
      await _song.setReleaseMode(ReleaseMode.stop);
      await _song.play(AssetSource(asset), volume: 0.9);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> pauseSong(bool pause) async {
    try {
      pause ? await _song.pause() : await _song.resume();
    } catch (_) {}
  }

  Future<void> stopSong() async {
    try {
      await _song.stop();
    } catch (_) {}
  }

  /// Where the song is, for the karaoke words; null if unknown.
  Future<Duration?> songPosition() async {
    try {
      return await _song.getCurrentPosition();
    } catch (_) {
      return null;
    }
  }

  /// Called on every tap: starts the music the browser held back.
  void unlock() {
    if (_track != null && _playing == null && musicOn && sfxOn) _applyMusic();
  }

  /// The app went to the background (or came back).
  Future<void> pauseMusic(bool pause) async {
    if (_playing == null) return;
    try {
      pause ? await _music.pause() : await _music.resume();
    } catch (_) {}
  }

  void _duck() {
    if (_playing == null) return;
    _music.setVolume(speaking.value ? _duckedVolume : _musicVolume).catchError((_) {});
  }
}

/// Every sentence a question may read aloud: the question itself, the
/// answer after a mistake, and the names of its options and chips when
/// tapped. Used to fetch a lesson's clips ahead, and by
/// test/voice_texts_test.dart to list what the voice pack must contain.
List<String> speechTexts(Question q, Lang lang) {
  final en = lang == Lang.en;
  String tok(String t) => speakableToken(t, lang);
  final ans = q.answerText;
  return [
    questionSpeech(q),
    if (ans != null && !Glyph.hasToken(ans)) '${wrongAnswerLead(lang)} ${tok(ans)}',
    ...switch (q) {
      ChoiceQuestion(:final options) => options.map(tok),
      FillBlankQuestion(:final options) => options.map(tok),
      ArrangeQuestion(:final answer, :final distractors) => [...answer, ...distractors].map(tok),
      MatchQuestion(:final pairs) => [for (final p in pairs) ...[tok(p.$1), tok(p.$2)]],
      MemoryQuestion(:final pairs) => [for (final p in pairs) ...[tok(p.$1), tok(p.$2)]],
      SortQuestion(:final groups, :final items) => [...groups, ...items.expand((g) => g).map(tok)],
      SelectQuestion(:final cells) => cells.map(tok),
      TapOrderQuestion(:final labels) => labels.map(tok),
      GridFillQuestion(:final symbols) => symbols.map(tok),
      CounterQuestion(:final plates) => [for (var i = 0; i <= plates.fold<int>(10, (m, p) => max(m, p.target + 2)); i++) '$i'],
      _ => const <String>[],
    },
    if (en) 'Not quite, we will try again later' else 'Chưa đúng rồi, mình thử lại sau nhé',
  ];
}

/// "Chưa đúng rồi. Đáp án là" — said before the right answer.
String wrongAnswerLead(Lang lang) => lang == Lang.en ? 'Not quite. The answer is' : 'Chưa đúng rồi. Đáp án là';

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
