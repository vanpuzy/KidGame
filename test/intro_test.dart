import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kid/data/ages.dart';
import 'package:game_kid/data/profile.dart';
import 'package:game_kid/state/app_state.dart';
import 'package:game_kid/widgets/buddy.dart';
import 'package:game_kid/widgets/cartoon.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // Tapping the title card used to stop the animation: the curtains stayed
  // shut and the game never started.
  for (final taps in [1, 3]) {
    testWidgets('tapping the intro $taps× opens the curtains and starts the game', (tester) async {
      var opened = 0, done = 0;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: EpisodeIntro(
            kicker: 'Luyện tập',
            title: 'Mê cung',
            buddy: BuddyKind.owl,
            onOpen: () => opened++,
            onDone: () => done++,
          ),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 400));
      for (var i = 0; i < taps; i++) {
        await tester.tap(find.byType(EpisodeIntro));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump(const Duration(milliseconds: 1500));
      expect(opened, 1);
      expect(done, 1);
      await tester.pumpWidget(const SizedBox());
    });
  }

  test('a parent can open every game on the map', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await AppState.load();
    s.saveProfile(name: 'Su', gender: Gender.girl, age: AgeBand.all[0], interests: {}, skills: {});
    expect(s.openAll, isFalse);
    s.setOpenAll(true);
    expect((await AppState.load()).openAll, isTrue);
  });
}
