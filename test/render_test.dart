import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kid/data/ages.dart';
import 'package:game_kid/data/curriculum.dart';
import 'package:game_kid/data/levels.dart';
import 'package:game_kid/data/profile.dart';
import 'package:game_kid/models/game.dart';
import 'package:game_kid/screens/home_screen.dart';
import 'package:game_kid/screens/lesson_screen.dart';
import 'package:game_kid/screens/onboarding_screen.dart';
import 'package:game_kid/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final lang in Lang.values) {
    testWidgets('home and every game render on a phone screen ($lang)', (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      Curriculum.current = Curriculum.parse(File(Curriculum.assetPath).readAsStringSync());
      addTearDown(() => Curriculum.current = null);
      final state = await AppState.load();
      state.saveProfile(
        name: 'Minh Khang',
        gender: Gender.boy,
        age: AgeBand.all[0],
        interests: {'animals', 'food'},
        skills: {'observe', 'math'},
      );
      // No audio plugins in widget tests.
      state.setVoice(false);
      state.setSfx(false);
      state.setLang(lang);

      Widget app(Widget home) => AppScope(state: state, child: MaterialApp(home: home));

      for (final tab in [0, 1, 2, 3, 4, 5]) {
        await tester.pumpWidget(app(HomeScreen(key: UniqueKey(), initialTab: tab)));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull, reason: 'tab $tab');
      }

      // Every welcome step (edit mode starts prefilled, so all can be reached).
      await tester.pumpWidget(app(OnboardingScreen(key: UniqueKey(), editing: true)));
      for (var step = 0; step < 5; step++) {
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull, reason: 'welcome step $step');
        if (step < 4) await tester.tap(find.byKey(const ValueKey('onbNext')));
      }

      for (final level in allLevels) {
        for (var i = 0; i < level.games.length; i++) {
          final game = level.games[i];
          final qs = buildGameLesson(game, G(Random(i + level.level * 31), lang));
          for (final q in qs) {
            await tester.pumpWidget(app(LessonScreen(
              key: UniqueKey(),
              questions: [q],
              color: level.color,
              levelId: level.id,
              gameIndex: i,
              gameCode: game.code,
            )));
            await tester.pump(const Duration(milliseconds: 300));
            expect(tester.takeException(), isNull, reason: '${game.code} ${q.key}');
          }
        }
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });
  }
}
