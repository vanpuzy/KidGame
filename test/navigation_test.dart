import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kid/data/ages.dart';
import 'package:game_kid/data/profile.dart';
import 'package:game_kid/screens/home_screen.dart';
import 'package:game_kid/screens/lesson_screen.dart';
import 'package:game_kid/screens/path_screen.dart';
import 'package:game_kid/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Two frames: one to build the new route, one to finish its transition.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  testWidgets('tabs switch and practice / first game start a lesson', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.load();
    state.setVoice(false);
    state.setSfx(false);
    await tester.pumpWidget(AppScope(state: state, child: const MaterialApp(home: HomeScreen())));
    await tester.pump(const Duration(milliseconds: 300));

    // First launch: the welcome steps for the parent.
    Future<void> tap(String key) async {
      await tester.ensureVisible(find.byKey(ValueKey(key)));
      await tester.pump();
      await tester.tap(find.byKey(ValueKey(key)));
      await tester.pump(const Duration(milliseconds: 400));
    }

    expect(find.text('Chào bố mẹ!'), findsOneWidget);
    await tap('onbNext');
    await tester.enterText(find.byKey(const ValueKey('onbName')), 'Su');
    await tap('gender_girl');
    await tap('onbNext');
    expect(find.text('Su mấy tuổi?'), findsOneWidget);
    // An age must be chosen before going on.
    await tap('onbNext');
    expect(find.text('Su mấy tuổi?'), findsOneWidget);
    await tap('age0');
    await tap('onbNext');
    await tap('interest_vehicles');
    await tap('interest_animals');
    await tap('onbNext');
    await tap('skill_observe');
    await tap('onbNext');
    await tap('onbNext'); // language & voice
    expect(find.text('Sẵn sàng rồi, Su!'), findsOneWidget);
    expect(state.onboarded, isFalse);
    await tap('onbNext');
    expect(state.onboarded, isTrue);
    expect(state.age?.ages, '3–4 tuổi');
    expect(state.childName, 'Su');
    expect(state.avatar, '👧');
    expect(state.interests, {'vehicles', 'animals'});
    expect(state.skills, {'observe'});

    // The bottom bar stays a bar: it must not cover the page.
    expect(tester.getSize(find.byType(PathScreen)).height, greaterThan(500));

    // Bottom tab "Luyện tập" shows the practice page.
    await tester.tap(find.text('Luyện tập').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Ôn tập tổng hợp').hitTestable(), findsOneWidget);

    // Its start button opens a lesson.
    await tester.tap(find.text('BẮT ĐẦU').hitTestable().first);
    await _settle(tester);
    expect(find.byType(LessonScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(LessonScreen))).pop();
    await _settle(tester);

    // "Chơi theo loại câu hỏi": a kind tile opens a lesson of that kind.
    final kind = find.byKey(const ValueKey('kind_tim_bong'));
    await tester.ensureVisible(kind);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(kind);
    await _settle(tester);
    expect(find.byType(LessonScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(LessonScreen))).pop();
    await _settle(tester);

    // Back to "Học": tap the first game, then "Bắt đầu" in the sheet.
    await tester.tap(find.text('Học').last);
    await tester.pump(const Duration(milliseconds: 300));
    // The first game node sits just under its "BẮT ĐẦU" bubble.
    final bubble = tester.getCenter(find.text('BẮT ĐẦU').hitTestable());
    await tester.tapAt(bubble + const Offset(0, 70));
    await _settle(tester);
    await tester.tap(find.text('BẮT ĐẦU').hitTestable().last);
    await _settle(tester);
    expect(find.byType(LessonScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('an older child starts at their level; easier levels are open', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.load();
    state.setVoice(false);
    state.setSfx(false);
    state.saveProfile(name: null, gender: Gender.unset, age: AgeBand.all[2], interests: {}, skills: {}); // 5–6 tuổi: levels 7–9
    await tester.pumpWidget(AppScope(state: state, child: const MaterialApp(home: HomeScreen())));
    await tester.pump(const Duration(milliseconds: 600));
    // "CHƠI TIẾP" sits on level 7, the first level of this age.
    expect(find.text('CHƠI TIẾP'), findsOneWidget);
    expect(find.text('BẮT ĐẦU'), findsNothing);
    // The age stays when saved and loaded again.
    final again = await AppState.load();
    expect(again.ageId, 2);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });
}
