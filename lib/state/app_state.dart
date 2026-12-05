import 'dart:convert';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/ages.dart';
import '../data/profile.dart';
import '../models/game.dart';
import '../models/quests.dart';
import '../services/audio.dart';

String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Whole days from day key [a] to day key [b] (UTC, so DST cannot skew it).
int daysBetween(String a, String b) =>
    DateTime.parse('${b}T00:00:00Z').difference(DateTime.parse('${a}T00:00:00Z')).inDays;

/// What a child can buy in the shop.
enum ShopItem { refill, freeze, avatar }

/// Player progress, saved locally (works on Android, iOS and web).
class AppState extends ChangeNotifier {
  AppState._(this._prefs);

  static const _storageKey = 'be_thong_minh_state_v2';
  static const maxHearts = 5;
  static const heartRegen = Duration(minutes: 20);
  static const refillCost = 50;
  static const dailyGoal = 30;
  static const freezeCost = 30;
  static const maxFreezes = 2;
  static const avatarCost = 40;

  /// Avatars for the profile: the first three are free, the rest are sold
  /// in the shop.
  static const avatars = ['🧒', '👦', '👧', '🦊', '🐼', '🐨', '🐰', '🐧', '🐯', '🦄', '🐲', '🤖'];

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
  int bestStreak = 0;
  int perfectLessons = 0;
  int streakFreezes = 0;
  String avatar = avatars.first;

  /// The cartoon friend who plays along (BuddyKind name).
  String buddy = 'owl';

  /// The child's age group (AgeBand.all index); null until chosen.
  int? ageId;
  AgeBand? get age => AgeBand.byId(ageId);

  /// Question maker settings for this child.
  G gen(Random r) => G(r, lang, age, likedFor(interests), childName);
  static final freeAvatars = {for (final g in Gender.values) g.icon};
  final Set<String> ownedAvatars = {...freeAvatars};

  // ---------------- About the child (asked on first launch) ----------------

  /// Whether the parent has gone through the welcome steps.
  bool onboarded = false;

  /// The child's name or nickname; null if not given.
  String? childName;
  Gender gender = Gender.unset;

  /// Interest ids (data/profile.dart): their pictures appear more often.
  final Set<String> interests = {};

  /// SkillFocus ids: suggested first in the Practice tab.
  final Set<String> skills = {};

  /// How the app calls the child: their name, or "bé".
  String get callName => (childName?.isNotEmpty ?? false) ? childName! : (lang == Lang.en ? 'buddy' : 'bé');

  /// Question kinds (kinds.dart) the parent wants trained more.
  Set<String> get focusKinds => {
        for (final id in skills) ...?SkillFocus.byId(id)?.kinds,
      };

  void saveProfile({
    required String? name,
    required Gender gender,
    required AgeBand age,
    required Set<String> interests,
    required Set<String> skills,
  }) {
    final n = name?.trim();
    childName = n == null || n.isEmpty ? null : n;
    // The avatar follows the gender until the child picks another one.
    if (freeAvatars.contains(avatar)) avatar = gender.icon;
    this.gender = gender;
    ageId = age.id;
    this.interests
      ..clear()
      ..addAll(interests);
    this.skills
      ..clear()
      ..addAll(skills);
    onboarded = true;
    _changed();
  }
  final Set<String> _openedChests = {};

  // Today's counters for daily quests (reset when the day changes).
  String? _questDay;
  final Map<QuestKind, int> _questCount = {};
  final Set<String> _claimedQuests = {};
  Lang lang = Lang.vi;
  bool voiceOn = true;
  bool sfxOn = true;
  bool cuteVoice = true;

  /// Home voice server typed by the parent ("192.168.1.10"), or ''.
  String serverAddress = '';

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
      ..sfxOn = sfxOn
      ..cuteVoice = cuteVoice
      ..customServer = serverAddress;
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

  /// Saves the server address and looks for the server again.
  Future<void> setServerAddress(String a) async {
    serverAddress = Audio.normalizeServer(a);
    _applyAudio();
    _changed();
    await Audio.instance.findServer();
  }

  void setCuteVoice(bool v) {
    cuteVoice = v;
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
    cuteVoice = j['cuteVoice'] as bool? ?? true;
    serverAddress = j['serverAddress'] as String? ?? '';
    bestStreak = j['bestStreak'] as int? ?? _streak;
    perfectLessons = j['perfectLessons'] as int? ?? 0;
    streakFreezes = j['streakFreezes'] as int? ?? 0;
    for (final a in (j['ownedAvatars'] as List? ?? const [])) {
      if (avatars.contains(a)) ownedAvatars.add(a as String);
    }
    ageId = AgeBand.byId(j['age'] as int?)?.id;
    // Players from before the welcome steps already chose an age.
    onboarded = j['onboarded'] as bool? ?? ageId != null;
    childName = j['childName'] as String?;
    gender = Gender.byName(j['gender'] as String?);
    interests.addAll([for (final i in (j['interests'] as List? ?? const [])) if (Interest.byId('$i') != null) '$i']);
    skills.addAll([for (final i in (j['skills'] as List? ?? const [])) if (SkillFocus.byId('$i') != null) '$i']);
    final av = j['avatar'] as String?;
    if (av != null && ownedAvatars.contains(av)) avatar = av;
    buddy = j['buddy'] as String? ?? 'owl';
    _openedChests.addAll([for (final c in (j['chests'] as List? ?? const [])) '$c']);
    _questDay = j['questDay'] as String?;
    final qc = j['questCount'] as Map<String, dynamic>?;
    qc?.forEach((k, v) {
      final kind = QuestKind.values.where((q) => q.name == k).firstOrNull;
      if (kind != null) _questCount[kind] = v as int;
    });
    _claimedQuests.addAll([for (final c in (j['claimedQuests'] as List? ?? const [])) '$c']);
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
        'cuteVoice': cuteVoice,
        'serverAddress': serverAddress,
        'bestStreak': bestStreak,
        'perfectLessons': perfectLessons,
        'streakFreezes': streakFreezes,
        'avatar': avatar,
        'buddy': buddy,
        'age': ageId,
        'onboarded': onboarded,
        'childName': childName,
        'gender': gender.name,
        'interests': interests.toList(),
        'skills': skills.toList(),
        'ownedAvatars': ownedAvatars.toList(),
        'chests': _openedChests.toList(),
        'questDay': _questDay,
        'questCount': {for (final e in _questCount.entries) e.key.name: e.value},
        'claimedQuests': _claimedQuests.toList(),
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

  /// Days missed since the last active day (0 if active today or yesterday).
  int get _missedDays {
    final last = _lastActiveDay;
    if (last == null) return 0;
    return max(0, daysBetween(last, dayKey(DateTime.now())) - 1);
  }

  /// The streak survives missed days while there are enough streak freezes.
  int get streak => _missedDays <= streakFreezes ? _streak : 0;

  bool get practicedToday => _lastActiveDay == dayKey(DateTime.now());

  int get todayXp => _todayKey == dayKey(DateTime.now()) ? _todayXp : 0;

  void _recordActivity(int gainedXp) {
    final now = DateTime.now();
    final t = dayKey(now);
    final y = dayKey(now.subtract(const Duration(days: 1)));
    if (_lastActiveDay != t) {
      final missed = _missedDays;
      if (_lastActiveDay == y) {
        _streak++;
      } else if (_lastActiveDay != null && missed <= streakFreezes) {
        // Streak freezes cover the missed days.
        streakFreezes -= missed;
        _streak++;
      } else {
        _streak = 1;
      }
      _lastActiveDay = t;
      bestStreak = max(bestStreak, _streak);
    }
    if (_todayKey != t) {
      _todayKey = t;
      _todayXp = 0;
    }
    _todayXp += gainedXp;
    xp += gainedXp;
    lessonsDone++;
    _bump(QuestKind.xp, gainedXp);
  }

  // ---------------- Daily quests ----------------

  void _rollQuestDay() {
    final t = dayKey(DateTime.now());
    if (_questDay == t) return;
    _questDay = t;
    _questCount.clear();
    _claimedQuests.clear();
  }

  void _bump(QuestKind kind, [int by = 1]) {
    _rollQuestDay();
    _questCount[kind] = (_questCount[kind] ?? 0) + by;
  }

  /// Today's three quests.
  List<Quest> get quests => questsFor(dayKey(DateTime.now()));

  int questProgress(Quest q) {
    _rollQuestDay();
    return min(q.target, _questCount[q.kind] ?? 0);
  }

  bool questDone(Quest q) => questProgress(q) >= q.target;

  bool questClaimed(Quest q) {
    _rollQuestDay();
    return _claimedQuests.contains(q.id);
  }

  /// Quests finished but not yet claimed (for the tab badge).
  int get questsToClaim => quests.where((q) => questDone(q) && !questClaimed(q)).length;

  /// Opens the quest chest. Returns the gems won, or 0 if not claimable.
  int claimQuest(Quest q) {
    if (!questDone(q) || questClaimed(q)) return 0;
    _claimedQuests.add(q.id);
    gems += q.reward;
    _changed();
    return q.reward;
  }

  /// Called for every correct answer in a lesson or practice.
  void recordCorrect() {
    _bump(QuestKind.correct);
    _changed();
  }

  // ---------------- Shop ----------------

  bool buy(ShopItem item, {String? avatarEmoji}) {
    switch (item) {
      case ShopItem.refill:
        if (hearts >= maxHearts) return false;
        return refillHearts();
      case ShopItem.freeze:
        if (streakFreezes >= maxFreezes || gems < freezeCost) return false;
        gems -= freezeCost;
        streakFreezes++;
      case ShopItem.avatar:
        final a = avatarEmoji;
        if (a == null || ownedAvatars.contains(a) || gems < avatarCost) return false;
        gems -= avatarCost;
        ownedAvatars.add(a);
        avatar = a;
    }
    _changed();
    return true;
  }

  /// Age is a setting: [reset] keeps it (and the rest of the child's profile).
  void setAge(AgeBand band) {
    ageId = band.id;
    _changed();
  }

  void chooseBuddy(String b) {
    buddy = b;
    _changed();
  }

  void chooseAvatar(String a) {
    if (!ownedAvatars.contains(a)) return;
    avatar = a;
    _changed();
  }

  // ---------------- Treasure chests on the path ----------------

  bool chestOpened(String id) => _openedChests.contains(id);

  /// Opens a chest once. Returns the gems inside, or 0 if already opened.
  int openChest(String id) {
    if (!_openedChests.add(id)) return 0;
    final won = 5 + Random().nextInt(11);
    gems += won;
    _changed();
    return won;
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
    _bump(QuestKind.lessons);
    if (stars == 3) {
      perfectLessons++;
      _bump(QuestKind.perfect);
    }
    _recordActivity(gainedXp);
    _changed();
  }

  /// Explore activities (colouring, tracing...): best stars per activity
  /// id are kept with the games' stars under `act:<id>`.
  int activityStars(String id) => starsOf('act:$id');

  /// Times an activity was finished, for "Đã chơi" counters.
  int activityPlays(String id) => _progress['act:$id'] ?? 0;

  /// Finishing an activity: a few gems and XP, counts as practice for quests.
  void completeActivity(String id, {int stars = 3, int gainedXp = 5}) {
    _stars['act:$id'] = max(activityStars(id), stars);
    _progress['act:$id'] = activityPlays(id) + 1;
    gems += 2;
    _bump(QuestKind.practice);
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
    _bump(QuestKind.practice);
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
    bestStreak = 0;
    perfectLessons = 0;
    streakFreezes = 0;
    avatar = gender.icon;
    ownedAvatars
      ..clear()
      ..addAll(freeAvatars);
    _openedChests.clear();
    _questDay = null;
    _questCount.clear();
    _claimedQuests.clear();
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
