import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kid/data/ages.dart';
import 'package:game_kid/data/exam.dart';
import 'package:game_kid/data/kinds.dart';
import 'package:game_kid/data/profile.dart';
import 'package:game_kid/models/game.dart';
import 'package:game_kid/models/question.dart';
import 'package:game_kid/screens/exam_screen.dart';
import 'package:game_kid/screens/home_screen.dart';
import 'package:game_kid/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> _state() async {
  SharedPreferences.setMockInitialValues({});
  final s = await AppState.load();
  s.saveProfile(name: 'Su', gender: Gender.girl, age: AgeBand.all[1], interests: {}, skills: {'math'});
  s.setVoice(false);
  s.setSfx(false);
  return s;
}

void _valid(ExamItem it, String where) {
  final q = it.question;
  expect(q.prompt.trim(), isNotEmpty, reason: where);
  expect(QuestionKind.skillName(it.skill), isNotNull, reason: '$where skill ${it.skill}');
  switch (q) {
    case ChoiceQuestion():
      expect(q.options.length, greaterThanOrEqualTo(2), reason: '$where ${q.prompt}');
      expect(q.options.toSet().length, q.options.length, reason: '$where ${q.prompt} ${q.options}');
      expect(q.answer, inInclusiveRange(0, q.options.length - 1), reason: '$where ${q.prompt} ${q.options}');
    case FillBlankQuestion():
      expect(q.options.toSet().length, q.options.length, reason: '$where ${q.prompt}');
      expect(q.answer, inInclusiveRange(0, q.options.length - 1), reason: '$where ${q.prompt}');
      expect(q.options.length, greaterThanOrEqualTo(2), reason: '$where ${q.prompt}');
    case ArrangeQuestion():
      expect(q.answer.length, greaterThanOrEqualTo(2), reason: where);
      expect(q.answer.toSet().length, q.answer.length, reason: '$where ${q.answer}');
    default:
      fail('$where: unexpected ${q.runtimeType}');
  }
}

void main() {
  test('every kind gives valid questions of its own subject', () {
    expect({for (final t in examTypes) t.id}.length, examTypes.length);
    for (final t in examTypes) {
      for (var seed = 0; seed < 300; seed++) {
        final it = t.make(G(Random(seed), Lang.vi));
        expect(it.subject, t.subject, reason: t.id);
        _valid(it, '${t.id} seed $seed');
      }
    }
    for (final sub in ExamSubject.values) {
      for (final l in [ExamLevel.easy, ExamLevel.medium]) {
        expect(examTypes.any((t) => t.subject == sub && t.level == l), isTrue, reason: '${sub.id} ${l.name}');
      }
    }
  });

  test('a numbered test is always the same 10 questions, by plan and level', () {
    for (final l in ExamLevel.values) {
      for (var n = 1; n <= examCount; n++) {
        final a = buildExam(l, n), b = buildExam(l, n);
        expect(a.length, 10, reason: '${l.name} $n');
        expect([for (final x in a) x.question.key], [for (final x in b) x.question.key]);
        expect({for (final x in a) x.question.key}.length, 10, reason: '${l.name} đề $n has repeats');
        for (final MapEntry(key: sub, value: count) in examPlan.entries) {
          expect(a.where((x) => x.subject == sub).length, count, reason: '${l.name} đề $n ${sub.id}');
        }
      }
    }
    for (final t in examTypes) {
      final r = buildTypeReview(t, Random(3));
      expect(r.length, greaterThanOrEqualTo(4), reason: t.id);
    }
  });

  test('scores and saved results', () async {
    expect(examScore(7, 10), 7);
    expect(examScore(3, 4), 8);
    expect(examScore(0, 0), 0);
    final s = await _state();
    expect(s.examBest('de_1'), isNull);
    s.finishExam('de_1', 6, {'dem': (2, 3), 'cau': (1, 1)});
    s.finishExam('de_1', 4, {'dem': (1, 3)});
    expect(s.examBest('de_1'), 6);
    expect(s.examTries('de_1'), 2);
    expect(s.logOf(dayKey(DateTime.now())).skills['dem'], (3, 6));
  });

  for (final size in [const Size(360, 740), const Size(1280, 800)]) {
    testWidgets('exam tab and every question of every test render at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final s = await _state();
      Widget app(Widget home) => AppScope(state: s, child: MaterialApp(home: home));

      await tester.pumpWidget(app(const HomeScreen(initialTab: 3)));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('exam_1')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('level_3')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpWidget(app(const ExamTypesScreen()));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);

      final items = [
        for (final l in ExamLevel.values)
          for (var n = 1; n <= examCount; n++) ...buildExam(l, n),
        for (final t in examTypes) ...buildTypeReview(t, Random(9), count: 3),
      ];
      for (var i = 0; i < items.length; i++) {
        await tester.pumpWidget(app(ExamRunScreen(key: UniqueKey(), id: 't', title: 'T', build: () => [items[i]])));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull, reason: items[i].question.prompt);
      }
      await tester.pump(const Duration(seconds: 30));
    });
  }

  testWidgets('a test: answer, next, score, again', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final s = await _state();
    final q1 = ExamItem(ExamSubject.toan, 'dem', const ChoiceQuestion(prompt: 'Một cộng một?', options: ['2', '3'], answer: 0, grid: true));
    final q2 = ExamItem(ExamSubject.xaHoi, 'tu_nhien', const ChoiceQuestion(prompt: 'Cá sống ở đâu?', options: ['Dưới nước', 'Trên cây'], answer: 0));
    await tester.pumpWidget(AppScope(
      state: s,
      child: MaterialApp(home: ExamRunScreen(id: 'demo', title: 'Đề thử', build: () => [q1, q2])),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Câu 1/2'), findsOneWidget);
    // Read-aloud buttons: the child cannot read the question yet.
    expect(find.byKey(const ValueKey('examSpeak')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('examSpeak')));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('2'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('🎉 Đúng rồi!'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('examNext')));
    await tester.pump(const Duration(milliseconds: 600));

    await tester.tap(find.text('Trên cây'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('💡 Chưa đúng'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('examNext')));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('5/10 điểm'), findsOneWidget);
    expect(find.byKey(const ValueKey('examReview')), findsOneWidget);
    expect(s.examBest('demo'), 5);

    await tester.ensureVisible(find.byKey(const ValueKey('examAgain')));
    await tester.tap(find.byKey(const ValueKey('examAgain')));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Câu 1/2'), findsOneWidget);
    await tester.pump(const Duration(seconds: 30));
  });
}
