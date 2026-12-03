import 'dart:convert';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/game.dart';
import '../services/audio.dart';

String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Player progress, saved locally (works on Android, iOS and web).
class AppState extends ChangeNotifier {
  AppState._(this._prefs);

  static const _storageKey = 'be_thong_minh_state_v2';
  static const maxHearts = 5;
  static const heartRegen = Duration(minutes: 20);
  static const refillCost = 50;
  static const dailyGoal = 30;

  final SharedPreferences _prefs;

  int xp = 0;
  int gems = 30;
  int lessonsDone = 0;
  int _hearts = maxHearts;
  DateTime? _heartsSince;
  int _streak = 0;
  String? _lastActiveDay;
  int _todayXp = 0;
  String? _todayKey;
  final Map<String, int> _progress = {};
  final Map<String, int> _stars = {};
  Lang lang = Lang.vi;
  bool voiceOn = true;
  bool sfxOn = true;

  static Future<AppState> load() async {
    final prefs = await SharedPreferences.getInstance();
    final s = AppState._(prefs);
    final raw = prefs.getString(_storageKey);
    if (raw != null) {
      try {
        s._fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        // Corrupt data: start fresh.
      }
    }
    s._applyAudio();
    return s;
  }

  void _applyAudio() {
    Audio.instance
      ..lang = lang
      ..voiceOn = voiceOn
      ..sfxOn = sfxOn;
  }

  void setLang(Lang l) {
    lang = l;
    _applyAudio();
    _changed();
  }

  void setVoice(bool v) {
    voiceOn = v;
    _applyAudio();
    _changed();
  }

  void setSfx(bool v) {
    sfxOn = v;
    _applyAudio();
    _changed();
  }

  void _fromJson(Map<String, dynamic> j) {
    xp = j['xp'] as int? ?? 0;
    gems = j['gems'] as int? ?? 30;
    lessonsDone = j['lessonsDone'] as int? ?? 0;
    _hearts = j['hearts'] as int? ?? maxHearts;
    final hs = j['heartsSince'] as String?;
    _heartsSince = hs == null ? null : DateTime.tryParse(hs);
    _streak = j['streak'] as int? ?? 0;
    _lastActiveDay = j['lastActiveDay'] as String?;
    _todayXp = j['todayXp'] as int? ?? 0;
    _todayKey = j['todayKey'] as String?;
    final prog = j['progress'] as Map<String, dynamic>?;
    prog?.forEach((k, v) => _progress[k] = v as int);
    final st = j['stars'] as Map<String, dynamic>?;
    st?.forEach((k, v) => _stars[k] = v as int);
    lang = (j['lang'] as String?) == 'en' ? Lang.en : Lang.vi;
    voiceOn = j['voiceOn'] as bool? ?? true;
    sfxOn = j['sfxOn'] as bool? ?? true;
  }

  Map<String, dynamic> _toJson() => {
        'xp': xp,
        'gems': gems,
        'lessonsDone': lessonsDone,
        'hearts': _hearts,
        'heartsSince': _heartsSince?.toIso8601String(),
        'streak': _streak,
        'lastActiveDay': _lastActiveDay,
        'todayXp': _todayXp,
        'todayKey': _todayKey,
        'progress': _progress,
        'stars': _stars,
        'lang': lang.name,
        'voiceOn': voiceOn,
        'sfxOn': sfxOn,
      };

  void _changed() {
    notifyListeners();
    _prefs.setString(_storageKey, jsonEncode(_toJson()));
  }

  // ---------------- Hearts ----------------

  void _regen() {
    if (_hearts >= maxHearts) {
      _heartsSince = null;
      return;
    }
    final since = _heartsSince;
    if (since == null) {
      _heartsSince = DateTime.now();
      return;
    }
    final n = DateTime.now().difference(since).inSeconds ~/ heartRegen.inSeconds;
    if (n > 0) {
      _hearts = min(maxHearts, _hearts + n);
      _heartsSince = _hearts >= maxHearts ? null : since.add(heartRegen * n);
    }
  }

  int get hearts {
    _regen();
    return _hearts;
  }

  Duration? get nextHeartIn {
    _regen();
    if (_hearts >= maxHearts || _heartsSince == null) return null;
    return heartRegen - DateTime.now().difference(_heartsSince!);
  }

  void loseHeart() {
    _regen();
    if (_hearts > 0) _hearts--;
    _heartsSince ??= DateTime.now();
    _changed();
  }

  bool refillHearts() {
    if (gems < refillCost) return false;
    gems -= refillCost;
    _hearts = maxHearts;
    _heartsSince = null;
    _changed();
    return true;
  }

  // ---------------- Streak / XP ----------------

  int get streak {
    final now = DateTime.now();
    final t = dayKey(now);
    final y = dayKey(now.subtract(const Duration(days: 1)));
    return (_lastActiveDay == t || _lastActiveDay == y) ? _streak : 0;
  }

  bool get practicedToday => _lastActiveDay == dayKey(DateTime.now());

  int get todayXp => _todayKey == dayKey(DateTime.now()) ? _todayXp : 0;

  void _recordActivity(int gainedXp) {
    final now = DateTime.now();
    final t = dayKey(now);
    final y = dayKey(now.subtract(const Duration(days: 1)));
    if (_lastActiveDay != t) {
      _streak = _lastActiveDay == y ? _streak + 1 : 1;
      _lastActiveDay = t;
    }
    if (_todayKey != t) {
      _todayKey = t;
      _todayXp = 0;
    }
    _todayXp += gainedXp;
    xp += gainedXp;
    lessonsDone++;
  }

  // ---------------- Lessons ----------------

  /// Number of games finished (in order) in a level.
  int completed(String levelId) => _progress[levelId] ?? 0;

  /// Best stars (0–3) earned in a game.
  int starsOf(String gameCode) => _stars[gameCode] ?? 0;

  int get totalStars => _stars.values.fold(0, (a, b) => a + b);

  void completeLesson(String levelId, int gameIndex, String gameCode, int stars, int gainedXp, int gainedGems) {
    _progress[levelId] = max(completed(levelId), gameIndex + 1);
    _stars[gameCode] = max(starsOf(gameCode), stars);
    gems += gainedGems;
    _recordActivity(gainedXp);
    _changed();
  }

  /// Practice gives back one heart, like a little reward.
  void completePractice(int gainedXp) {
    _regen();
    if (_hearts < maxHearts) {
      _hearts++;
      if (_hearts >= maxHearts) _heartsSince = null;
    }
    gems += 2;
    _recordActivity(gainedXp);
    _changed();
  }

  void reset() {
    xp = 0;
    gems = 30;
    lessonsDone = 0;
    _hearts = maxHearts;
    _heartsSince = null;
    _streak = 0;
    _lastActiveDay = null;
    _todayXp = 0;
    _todayKey = null;
    _progress.clear();
    _stars.clear();
    _changed();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
