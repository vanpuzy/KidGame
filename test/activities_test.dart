import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kid/activities/activity.dart';
import 'package:game_kid/activities/coloring.dart';
import 'package:game_kid/activities/tracing.dart';
import 'package:game_kid/data/ages.dart';
import 'package:game_kid/data/profile.dart';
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

void main() {
  for (final size in [const Size(360, 740), const Size(1280, 800)]) {
    testWidgets('explore tab and every activity render at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final s = await _state();
      Widget app(Widget home) => AppScope(state: s, child: MaterialApp(home: home));

      await tester.pumpWidget(app(const HomeScreen(initialTab: 1)));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(find.text('Khám phá'), findsWidgets);
      expect(find.byKey(const ValueKey('card_coloring')), findsOneWidget);

      for (final a in allActivities) {
        await tester.pumpWidget(app(a.open()));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull, reason: a.id);
      }
      for (final p in coloringPictures) {
        await tester.pumpWidget(app(ColoringPage(key: UniqueKey(), picture: p)));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull, reason: p.id);
      }
      await tester.pump(const Duration(seconds: 20)); // let the talking timer end
    });
  }

  testWidgets('tapping the picture fills an area; finishing records it', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final s = await _state();
    final pic = coloringPictures.first;
    await tester.pumpWidget(AppScope(state: s, child: MaterialApp(home: ColoringPage(picture: pic))));
    await tester.pump();
    final canvas = find.byKey(const ValueKey('coloringCanvas'));
    final box = tester.getRect(canvas);
    final side = min(box.width, box.height);
    final origin = box.topLeft + Offset((box.width - side) / 2, (box.height - side) / 2);
    // Tap the middle of every area (bounds centre is inside these shapes).
    for (final r in pic.regions) {
      await tester.tapAt(origin + r.getBounds().center / 100 * side);
      await tester.pump();
    }
    await tester.tap(find.byKey(const ValueKey('coloringDone')));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.byKey(const ValueKey('activityAgain')), findsOneWidget);
    expect(s.activityPlays('coloring'), 1);
    expect(s.activityStars('coloring'), greaterThanOrEqualTo(2));
    await tester.pump(const Duration(seconds: 20));
  });

  testWidgets('tracing along the dots completes a shape; scribbling does not', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final s = await _state();
    final set = traceSets.first;
    await tester.pumpWidget(AppScope(state: s, child: MaterialApp(home: TracingScreen(set: set))));
    await tester.pump();
    final box = tester.getRect(find.byKey(const ValueKey('traceCanvas')));
    final side = min(box.width, box.height);
    final origin = box.topLeft + Offset((box.width - side) / 2, (box.height - side) / 2);
    Offset at(Offset grid) => origin + grid / 100 * side;

    // Scribble across the board: not accepted.
    final g = await tester.startGesture(at(const Offset(5, 5)));
    for (var i = 0; i < 40; i++) {
      await g.moveTo(at(Offset(5 + (i % 2) * 90, 5 + i * 2.2)));
    }
    await g.up();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('|'), findsOneWidget); // still on the first shape

    // Follow each stroke of the first shape.
    for (final stroke in set.items.first.strokes) {
      final gg = await tester.startGesture(at(stroke.first));
      for (var t = 0.0; t <= 1; t += 0.02) {
        final i = (t * (stroke.length - 1)).floor();
        final j = min(i + 1, stroke.length - 1);
        final f = t * (stroke.length - 1) - i;
        await gg.moveTo(at(Offset.lerp(stroke[i], stroke[j], f)!));
      }
      await gg.up();
    }
    await tester.pump(const Duration(milliseconds: 1500));
    // Moved on to the second shape: its tile is now highlighted and the
    // progress bar is empty again.
    final bar = tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
    expect(bar.value, 0);
    await tester.pump(const Duration(seconds: 20));
  });
}
