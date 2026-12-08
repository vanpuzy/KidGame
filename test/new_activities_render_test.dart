import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kid/activities/observe.dart';
import 'package:game_kid/activities/picture_math.dart';
import 'package:game_kid/activities/thinking.dart';
import 'package:game_kid/activities/toddler.dart';
import 'package:game_kid/data/ages.dart';
import 'package:game_kid/models/question.dart';
import 'package:game_kid/screens/lesson_screen.dart';
import 'package:game_kid/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('picture maths, thinking puzzles and toddler games fit a small phone', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.load();
    state.setVoice(false);
    state.setSfx(false);
    final qs = <Question>[
      for (var seed = 0; seed < 6; seed++) ...[
        for (final (_, max) in pictureMathLevels) ...pictureMathLesson(Random(seed), max),
        for (final age in AgeBand.all) ...thinkingLesson(Random(seed), age: age),
        ...toddlerLesson(Random(seed)),
        for (final age in AgeBand.all) ...observeLesson(Random(seed), age: age),
        ...sensesLesson(Random(seed)),
      ],
    ];
    for (final q in qs) {
      await tester.pumpWidget(AppScope(
        state: state,
        child: MaterialApp(home: LessonScreen(key: UniqueKey(), questions: [q], color: Colors.orange)),
      ));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull, reason: q.key);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });
}
