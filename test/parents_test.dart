import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kid/activities/culture.dart';
import 'package:game_kid/activities/folk_games.dart';
import 'package:game_kid/activities/folk_logic.dart';
import 'package:game_kid/data/ages.dart';
import 'package:game_kid/data/grade1.dart';
import 'package:game_kid/data/kinds.dart';
import 'package:game_kid/data/profile.dart';
import 'package:game_kid/screens/parent_screen.dart';
import 'package:game_kid/state/app_state.dart';
import 'package:game_kid/state/report.dart';
import 'package:game_kid/widgets/play_timer.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> _state() async {
  SharedPreferences.setMockInitialValues({});
  final s = await AppState.load();
  s.saveProfile(name: 'Su', gender: Gender.girl, age: AgeBand.all[1], interests: {}, skills: {'math'});
  s.setVoice(false);
  s.setSfx(false);
  return s;
}

/// Answers the parent gate shown on screen.
Future<void> _passGate(WidgetTester tester, {bool settle = true}) async {
  final q = tester.widget<Text>(find.byKey(const ValueKey('gateQuestion'))).data!;
  final m = RegExp(r'(\d+) × (\d+)').firstMatch(q)!;
  await tester.enterText(find.byKey(const ValueKey('gateAnswer')), '${int.parse(m[1]!) * int.parse(m[2]!)}');
  await tester.tap(find.byKey(const ValueKey('gateOk')));
  settle ? await tester.pumpAndSettle() : await tester.pump(const Duration(seconds: 1));
}

void main() {
  group('Ô ăn quan', () {
    test('a known move: sow, take again, then capture the right quan', () {
      final g = OAnQuan();
      g.play(4, 1);
      // 5 seeds from cell 4 reach 5..9; cell 10 is taken and sown 11, 0..3;
      // cell 4 is empty, so cell 5 (1 seed + the big quan) is captured.
      expect(g.small[0], 1);
      expect(g.bigs[0], 1);
      expect(g.score(0), 1 + OAnQuan.quanValue);
      expect(g.seeds[5], 0);
      expect(g.big[5], isFalse);
      expect(g.turn, 1);
    });

    test('random games always end and never lose a seed', () {
      for (var seed = 0; seed < 200; seed++) {
        final r = Random(seed);
        final g = OAnQuan();
        var n = 0;
        while (!g.over && n++ < 500) {
          final m = r.nextBool() ? g.bestMove(r) : (g.moves()..shuffle(r)).first;
          g.play(m.$1, m.$2);
          final onBoard = g.seeds.fold(0, (a, b) => a + b);
          final bigs = g.big.where((b) => b).length;
          expect(onBoard + g.small[0] + g.small[1], 50, reason: 'seed $seed');
          expect(bigs + g.bigs[0] + g.bigs[1], 2, reason: 'seed $seed');
        }
        expect(g.over, isTrue, reason: 'seed $seed');
      }
    });
  });

  group('Cờ gánh', () {
    test('starts with 8 pieces each, red first', () {
      final g = CoGanh();
      expect(g.count(0), 8);
      expect(g.count(1), 8);
      expect(g.turn, 0);
      expect(g.moves(), isNotEmpty);
    });

    test('gánh: moving between two enemy pieces wins both', () {
      final g = CoGanh()..board.clear();
      g.board[(2, 1)] = 0;
      g.board[(2, 3)] = 0;
      g.board[(0, 0)] = 0;
      g.board[(3, 2)] = 1;
      g.turn = 1;
      final changed = g.move((3, 2), (2, 2));
      expect(changed.toSet(), {(2, 1), (2, 3)});
      expect(g.count(1), 3);
    });

    test('vây: a piece that cannot move is won', () {
      final g = CoGanh()..board.clear();
      g.board[(0, 0)] = 0;
      g.board[(4, 4)] = 0;
      g.board[(0, 1)] = 1;
      g.board[(1, 0)] = 1;
      g.board[(2, 2)] = 1;
      g.turn = 1;
      final changed = g.move((2, 2), (1, 1));
      expect(changed, [(0, 0)]);
      expect(g.board[(0, 0)], 1);
    });

    test('random play keeps 16 pieces', () {
      for (var seed = 0; seed < 50; seed++) {
        final r = Random(seed);
        final g = CoGanh();
        for (var k = 0; k < 120 && g.winner == null; k++) {
          final m = g.bestMove(r, easy: r.nextBool());
          g.move(m.$1, m.$2);
          expect(g.count(0) + g.count(1), 16);
        }
      }
    });
  });

  group('Đi chợ', () {
    test('fewest notes add up to the price', () {
      for (var t = 1; t <= 15; t++) {
        expect(fewestNotes(t).fold(0, (a, b) => a + b), t);
      }
    });
  });

  group('report and time limit', () {
    test('time limit, bonus minutes, and the play log', () async {
      final s = await _state();
      expect(s.secondsLeft, isNull);
      s.setDailyLimit(10);
      expect(s.timeUp, isFalse);
      s.addPlayTime(600);
      expect(s.timeUp, isTrue);
      s.addBonusMinutes(5);
      expect(s.timeUp, isFalse);
      expect(s.secondsLeft, 300);
      // Saved and read back.
      final again = await AppState.load();
      expect(again.dailyLimit, 10);
      expect(again.todaySeconds, 600);
      expect(again.bonusMinutes, 5);
    });

    test('weekly report: strengths, weaknesses, suggestions, share text', () async {
      final s = await _state();
      s.recordSkill('dem', 9, 10);
      s.recordSkill('tinh_toan', 2, 8);
      s.recordSkill('quy_luat', 1, 2); // too few to judge
      s.addPlayTime(900);
      final rep = WeeklyReport(s);
      expect(rep.minutes, 15);
      expect(rep.asked, 20);
      expect(rep.strengths.map((k) => k.id), ['dem']);
      expect(rep.weaknesses.map((k) => k.id), ['tinh_toan']);
      expect(rep.suggestions.first, 'tinh_toan');
      expect(rep.shareText(), contains('Su'));
      expect(rep.shareText(), contains('Tính toán'));
      final math = grade1Goals.firstWhere((g) => g.skills.contains('tinh_toan'));
      expect(rep.goalProgress(math).total, 8);
    });

    test('every grade 1 goal and tip names a real skill', () {
      for (final g in grade1Goals) {
        for (final id in g.skills) {
          expect(QuestionKind.skillName(id), isNotNull, reason: id);
        }
      }
      for (final id in thinkingSkills) {
        expect(QuestionKind.skillName(id), isNotNull, reason: id);
      }
    });
  });

  for (final size in [const Size(360, 740), const Size(1280, 800)]) {
    testWidgets('parents corner renders with and without data at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final s = await _state();
      await tester.pumpWidget(AppScope(state: s, child: const MaterialApp(home: ParentScreen())));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Tuần này của Su'), findsOneWidget);
      s.recordSkill('dem', 9, 10);
      s.recordSkill('tinh_toan', 2, 8);
      s.addPlayTime(1300);
      s.setDailyLimit(20);
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('🌟 Bé làm tốt'), findsOneWidget);
      expect(find.byKey(const ValueKey('practise_tinh_toan')), findsOneWidget);
      await tester.scrollUntilVisible(find.textContaining('Lộ trình'), 300);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the gate keeps children out and lets parents in', (tester) async {
    final s = await _state();
    var opened = false;
    await tester.pumpWidget(AppScope(
      state: s,
      child: MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => opened = await parentGate(context),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('gateAnswer')), '1');
    await tester.tap(find.byKey(const ValueKey('gateOk')));
    await tester.pumpAndSettle();
    expect(find.text('Chưa đúng, bố mẹ thử lại nhé'), findsOneWidget);
    await _passGate(tester);
    expect(opened, isTrue);
  });

  testWidgets('when time is up the break screen shows; a parent can give more time', (tester) async {
    final s = await _state();
    s.setDailyLimit(10);
    s.addPlayTime(600);
    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(AppScope(
      state: s,
      child: MaterialApp(
        navigatorKey: nav,
        builder: (context, child) => PlayTimer(navigator: nav, child: child!),
        home: const Scaffold(body: Text('game')),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const ValueKey('breakTitle')), findsOneWidget);
    // Back does nothing for the child.
    await nav.currentState!.maybePop();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const ValueKey('breakTitle')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('breakParent')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('breakParent')));
    await tester.pump(const Duration(seconds: 1));
    await _passGate(tester, settle: false);
    await tester.tap(find.byKey(const ValueKey('more_10')));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const ValueKey('breakTitle')), findsNothing);
    expect(find.text('game'), findsOneWidget);
    expect(s.secondsLeft, 600);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 30));
  });

  testWidgets('a finished lesson is counted for its skill', (tester) async {
    final s = await _state();
    s.recordSkill(QuestionKind.idOfGame('L1_G03'), 3, 4);
    expect(s.logOf(dayKey(DateTime.now())).skills['tim_bong'], (3, 4));
  });

  testWidgets('market: buy what mum asked for and pay the right amount', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final s = await _state();
    // The screen draws its lists from this generator, in this order.
    final expected = Random(5);
    await tester.pumpWidget(AppScope(state: s, child: MaterialApp(home: MarketScreen(random: Random(5)))));
    await tester.pump();
    for (var trip = 0; trip < MarketScreen.trips; trip++) {
      final list = shoppingList(expected, 2); // age 4–5: two things
      // A wrong thing first: not added.
      final wrong = List.generate(marketGoods.length, (i) => i).firstWhere((i) => !list.contains(i));
      await tester.tap(find.byKey(ValueKey('good_$wrong')));
      await tester.pump();
      for (final i in list) {
        await tester.tap(find.byKey(ValueKey('good_$i')));
        await tester.pump();
      }
      expect(find.byKey(const ValueKey('marketTotal')), findsOneWidget);
      for (final n in fewestNotes(priceOf(list))) {
        await tester.tap(find.byKey(ValueKey('note_$n')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const ValueKey('marketPay')));
      await tester.pump(const Duration(milliseconds: 1500));
    }
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('activityAgain')), findsOneWidget);
    expect(s.activityPlays('di_cho'), 1);
    expect(s.logOf(dayKey(DateTime.now())).skills['tinh_toan'], (3, 3));
    await tester.pump(const Duration(seconds: 20));
  });

  testWidgets('Ô ăn quan: pick a cell and a direction, the move is shown and scored', (tester) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final s = await _state();
    await tester.pumpWidget(AppScope(state: s, child: MaterialApp(home: OAnQuanScreen(random: Random(1)))));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('vsFriend')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('oaq_4')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('dirRight')));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(tester.takeException(), isNull);
    // Same move as the logic test: 1 seed + the quan = 11 points.
    expect(find.textContaining('11 điểm'), findsOneWidget);
    expect(find.textContaining('Lượt của Bạn'), findsOneWidget);
    await tester.pump(const Duration(seconds: 20));
  });

  testWidgets('Cờ gánh: the computer (red) moves first, then the child can move', (tester) async {
    tester.view.physicalSize = const Size(500, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final s = await _state();
    await tester.pumpWidget(AppScope(state: s, child: MaterialApp(home: CoGanhScreen(random: Random(2)))));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Lượt: Bên xanh'), findsOneWidget);
    // Blue (3,0) can step up to (2,1)? only if free; (3,0) -> (3,1) is always free at the start.
    await tester.tap(find.byKey(const ValueKey('cg_3_0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('cg_3_1')));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Lượt: Bên xanh'), findsOneWidget);
    await tester.pump(const Duration(seconds: 20));
  });
}
