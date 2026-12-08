import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kid/data/ages.dart';
import 'package:game_kid/data/profile.dart';
import 'package:game_kid/data/songs.dart';
import 'package:game_kid/screens/home_screen.dart';
import 'package:game_kid/screens/stage_screen.dart';
import 'package:game_kid/state/app_state.dart';
import 'package:game_kid/widgets/buddy.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> _state([Map<String, Object> prefs = const {}]) async {
  SharedPreferences.setMockInitialValues(prefs);
  final s = await AppState.load();
  s.saveProfile(name: 'Su', gender: Gender.girl, age: AgeBand.all[1], interests: {}, skills: {'math'});
  s.setVoice(false);
  s.setSfx(false);
  return s;
}

/// Wins [n] stars with three-star games.
void _winStars(AppState s, int n) {
  for (var i = 0; i < n ~/ 3; i++) {
    s.completeLesson('L1', 0, 'G$i', 3, 0, 0);
  }
}

void main() {
  test('songs: words, timing and audio files agree', () {
    final songs = Song.parseAll(File('assets/songs/songs.json').readAsStringSync());
    expect(songs.length, greaterThanOrEqualTo(5));
    expect(songs.map((s) => s.id).toSet().length, songs.length);
    for (final s in songs) {
      expect(File('assets/${s.asset}').existsSync(), isTrue, reason: '${s.id}: run tool/gen_songs.py');
      var last = 0.0;
      for (final l in s.lines) {
        expect(l, isNotEmpty, reason: s.id);
        for (final w in l) {
          expect(w.text.trim(), isNotEmpty, reason: s.id);
          expect(w.start, greaterThanOrEqualTo(last), reason: '${s.id} ${w.text}');
          expect(w.end, greaterThan(w.start), reason: '${s.id} ${w.text}');
          last = w.end;
        }
      }
      expect(s.total.inMilliseconds / 1000, greaterThan(last), reason: s.id);
      // Karaoke position: before the first word nothing is lit.
      expect(s.at(0).word, -1);
      final first = s.lines.first.first;
      final mid = s.at((first.start + first.end) / 2);
      expect((mid.line, mid.word, mid.singing), (0, 0, true));
    }
  });

  test('hidden friends unlock with stars, are introduced once, and can be chosen', () async {
    final s = await _state();
    final first = BuddyKind.secret.first;
    expect(s.buddyUnlocked(first), isFalse);
    expect(s.nextBuddy, first);
    s.chooseBuddy(first.name);
    expect(s.buddy, isNot(first.name), reason: 'a locked friend cannot be chosen');

    _winStars(s, first.unlock + 2);
    expect(s.totalStars, greaterThanOrEqualTo(first.unlock));
    expect(s.newBuddies, [first]);
    s.meetBuddies(s.newBuddies);
    expect(s.newBuddies, isEmpty);
    s.chooseBuddy(first.name);
    expect(s.buddy, first.name);

    // Saved across restarts.
    final again = await AppState.load();
    expect(again.newBuddies, isEmpty);
    expect(again.buddy, first.name);
  });

  testWidgets('the stage: friends dance, hidden ones wait, songs and words show', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final s = await _state();
    await tester.runAsync(Song.load);
    var entered = false;
    await tester.pumpWidget(AppScope(
      state: s,
      child: MaterialApp(home: StageScreen(onEnter: () => entered = true)),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    for (final k in BuddyKind.values) {
      expect(find.byKey(ValueKey(k.hidden ? 'secret_${k.name}' : 'dancer_${k.name}')), findsOneWidget, reason: k.name);
    }
    expect(find.byKey(const ValueKey('stageNext')), findsOneWidget);
    expect(find.byKey(const ValueKey('song_sao')), findsOneWidget);
    expect(find.byKey(const ValueKey('stageLyrics')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('song_buom')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const ValueKey('stageEnter')));
    expect(entered, isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the app opens on the stage, then a new friend is introduced', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final s = await _state();
    await tester.runAsync(Song.load);
    _winStars(s, BuddyKind.secret.first.unlock + 2);
    await tester.pumpWidget(AppScope(state: s, child: const MaterialApp(home: HomeScreen(stageFirst: true))));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(StageScreen), findsOneWidget);
    // The new friend already dances on the stage.
    expect(find.byKey(ValueKey('dancer_${BuddyKind.secret.first.name}')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('stageEnter')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(ValueKey('newBuddy_${BuddyKind.secret.first.name}')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('newBuddyPick')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(s.buddy, BuddyKind.secret.first.name);
    expect(s.newBuddies, isEmpty);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox());
  });
}
