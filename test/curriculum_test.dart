import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game_kid/data/ages.dart';
import 'package:game_kid/data/content_pack.dart';
import 'package:game_kid/data/curriculum.dart';
import 'package:game_kid/data/kinds.dart';
import 'package:game_kid/data/levels.dart';
import 'package:game_kid/models/game.dart';
import 'package:game_kid/models/quests.dart';
import 'package:game_kid/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final json = Curriculum.parse(File(Curriculum.assetPath).readAsStringSync());

  group('JSON lesson plan', () {
    test('has 14 levels and the same games as Dart, each with a generator', () {
      expect(json.levels.length, 14);
      expect(json.games.length, greaterThanOrEqualTo(120));
      final dartCodes = allGames.map((g) => g.code).toSet();
      expect(json.games.keys.toSet(), dartCodes);
    });

    test('games sit in the same level, order and chapter as in Dart', () {
      for (final level in allLevels) {
        final info = json.levels[level.level]!;
        expect([for (final g in level.games) g.code], info.gameCodes, reason: level.id);
        for (final g in level.games) {
          final gi = json.games[g.code]!;
          expect(gi.chapterIcon, g.chapter.icon, reason: g.code);
          expect(gi.chapterName, g.chapter.name, reason: g.code);
          expect(gi.title, isNotEmpty, reason: g.code);
          expect(gi.mechanic, isNotEmpty, reason: g.code);
        }
      }
    });

    test('every chapter used in Dart is described in the JSON', () {
      for (final g in allGames) {
        expect(json.chapters[g.chapter.name]?.focus, isNotEmpty, reason: g.chapter.name);
      }
    });

    test('screens read names and examples from the JSON', () {
      Curriculum.current = json;
      addTearDown(() => Curriculum.current = null);
      final l1 = allLevels.first;
      expect(l1.displayName, 'Nhận diện Trực quan Cơ bản');
      expect(l1.displayNote, 'Chưa biết chữ, chưa biết số');
      final g = l1.games.first;
      expect(g.fullTitle, 'Tìm con vật theo tiếng kêu hoặc tên gọi');
      expect(g.example, contains('bò sữa'));
    });

    test('falls back to Dart names without the JSON', () {
      Curriculum.current = null;
      final g = allLevels.first.games.first;
      expect(g.fullTitle, g.title);
      expect(g.mechanic, g.how);
    });
  });

  group('Daily quests', () {
    test('three quests a day, one of them XP, no kind twice', () {
      for (var d = 1; d <= 28; d++) {
        final qs = questsFor('2026-02-${d.toString().padLeft(2, '0')}');
        expect(qs.length, 3);
        expect(qs.first.kind, QuestKind.xp);
        expect(qs.map((q) => q.kind).toSet().length, 3);
      }
      expect(questsFor('2026-12-04').map((q) => q.id), questsFor('2026-12-04').map((q) => q.id));
    });

    test('progress, claiming once, and rewards', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await AppState.load();
      s.setVoice(false);
      s.setSfx(false);
      final q = s.quests.first;
      expect(s.questDone(q), isFalse);
      expect(s.claimQuest(q), 0);
      s.completeLesson('L1', 0, 'L1_G01', 3, q.target, 0);
      expect(s.questDone(q), isTrue);
      expect(s.questsToClaim, greaterThanOrEqualTo(1));
      final before = s.gems;
      expect(s.claimQuest(q), q.reward);
      expect(s.gems, before + q.reward);
      expect(s.claimQuest(q), 0, reason: 'only once');
    });
  });

  group('Shop, chests and streak', () {
    test('buying freezes and avatars spends gems', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await AppState.load();
      s.gems = 100;
      expect(s.buy(ShopItem.freeze), isTrue);
      expect(s.streakFreezes, 1);
      expect(s.gems, 100 - AppState.freezeCost);
      expect(s.buy(ShopItem.freeze), isTrue);
      expect(s.buy(ShopItem.freeze), isFalse, reason: 'max ${AppState.maxFreezes}');
      s.gems = AppState.avatarCost;
      expect(s.buy(ShopItem.avatar, avatarEmoji: '🦊'), isTrue);
      expect(s.avatar, '🦊');
      expect(s.buy(ShopItem.avatar, avatarEmoji: '🐼'), isFalse, reason: 'no gems left');
      expect(s.buy(ShopItem.refill), isFalse, reason: 'hearts already full');
    });

    test('a chest opens only once', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await AppState.load();
      final g0 = s.gems;
      final won = s.openChest('L1_chest4');
      expect(won, inInclusiveRange(5, 15));
      expect(s.gems, g0 + won);
      expect(s.openChest('L1_chest4'), 0);
      expect(s.chestOpened('L1_chest4'), isTrue);
    });

    test('a streak freeze covers one missed day', () async {
      final today = DateTime.now();
      final twoDaysAgo = dayKey(today.subtract(const Duration(days: 2)));
      SharedPreferences.setMockInitialValues({
        'be_thong_minh_state_v2': '{"streak":5,"lastActiveDay":"$twoDaysAgo","streakFreezes":1,"bestStreak":5}',
      });
      final s = await AppState.load();
      expect(s.streak, 5, reason: 'kept alive by the freeze');
      s.completePractice(5);
      expect(s.streak, 6);
      expect(s.streakFreezes, 0, reason: 'freeze used up');
      expect(s.bestStreak, 6);
    });

    test('without a freeze a missed day resets the streak', () async {
      final twoDaysAgo = dayKey(DateTime.now().subtract(const Duration(days: 2)));
      SharedPreferences.setMockInitialValues({
        'be_thong_minh_state_v2': '{"streak":5,"lastActiveDay":"$twoDaysAgo"}',
      });
      final s = await AppState.load();
      expect(s.streak, 0);
      s.completePractice(5);
      expect(s.streak, 1);
    });
  });

  group('kinds of questions and ages', () {
    test('every game belongs to exactly one kind', () {
      final all = [for (final k in allKinds) ...k.games];
      expect(all.toSet().length, all.length, reason: 'một trò nằm ở 2 loại');
      expect(all.toSet(), allGames.map((g) => g.code).toSet());
      expect(allKinds.map((k) => k.id).toSet().length, allKinds.length);
    });

    test('age groups cover the 14 levels in order', () {
      var next = 1;
      for (final b in AgeBand.all) {
        expect(b.firstLevel, next, reason: b.ages);
        expect(b.lastLevel, greaterThanOrEqualTo(b.firstLevel));
        next = b.lastLevel + 1;
      }
      expect(next, 15);
      expect(AgeBand.forLevel(1).id, 0);
      expect(AgeBand.forLevel(7).id, 2);
      expect(AgeBand.forLevel(12).id, 3);
      expect(AgeBand.forLevel(14).id, 4);
    });

    test('book packs use known kinds and difficulties', () {
      final ids = allKinds.map((k) => k.id).toSet();
      for (final f in Directory('data/content/packs').listSync().whereType<File>().where((f) => f.path.endsWith('.json'))) {
        final g = GameContent.parse(f.readAsStringSync());
        for (final q in g.questions) {
          if (q.kind != null) expect(ids, contains(q.kind), reason: f.path);
          if (q.json['do_kho'] != null) expect([1, 2, 3], contains(q.difficulty), reason: f.path);
        }
      }
    });

    test('a lesson of every kind can be built for every age', () {
      for (final age in [null, ...AgeBand.all]) {
        for (final k in allKinds) {
          if (gamesOfKind(k, age).isEmpty) continue;
          final qs = buildKindLesson(k, G(Random(3), Lang.vi, age));
          expect(qs, isNotEmpty, reason: '${k.id} ${age?.ages}');
        }
      }
    });

    test('age picks book questions of the right difficulty', () {
      final c = GameContent.parse('''{"code": "L1_G03", "mode": "custom", "questions": [
        {"type": "truefalse", "prompt": "dễ", "answer": true, "do_kho": 1},
        {"type": "truefalse", "prompt": "khó", "answer": true, "do_kho": 3}]}''');
      List<String> prompts(int band) =>
          forAge(c.questions, G(Random(1), Lang.vi, AgeBand.all[band])).map((q) => q.json['prompt'] as String).toList();
      expect(prompts(0), ['dễ']);
      expect(prompts(2), ['khó']);
      expect(forAge(c.questions, G(Random(1), Lang.vi)).length, 2);
    });
  });
}
