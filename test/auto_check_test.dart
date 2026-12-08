import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kid/models/question.dart';
import 'package:game_kid/screens/lesson_complete_screen.dart';
import 'package:game_kid/screens/lesson_screen.dart';
import 'package:game_kid/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Answers are graded without a "Kiểm tra" button: a wrong pick lets the
/// child try again for a star less, a right one shows the stars and moves on.
void main() {
  testWidgets('no check button: wrong tries cost stars, right answers move on by themselves', (tester) async {
    tester.view.physicalSize = const Size(400, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final s = await AppState.load();
    s.setVoice(false);
    s.setSfx(false);
    const q1 = ChoiceQuestion(prompt: 'Số nào lớn nhất?', options: ['7', '2', '5', '1'], answer: 0, grid: true);
    const q2 = ChoiceQuestion(prompt: 'Số nào bé nhất?', options: ['7', '2', '5', '1'], answer: 3, grid: true);
    await tester.pumpWidget(AppScope(
      state: s,
      child: const MaterialApp(home: LessonScreen(questions: [q1, q2], color: Colors.green, levelId: 'L1', gameCode: 'L1_G01')),
    ));
    // The episode title card plays, then the curtains open.
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('KIỂM TRA'), findsNothing);
    expect(find.text('Kiểm tra'), findsNothing);
    int brightStars() => tester
        .widgetList<Opacity>(find.ancestor(of: find.text('⭐'), matching: find.byType(Opacity)))
        .where((o) => o.opacity == 1)
        .length;
    expect(brightStars(), 3);

    // A wrong pick: graded by itself, "try again", one star gone.
    await tester.tap(find.text('2'));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('Chưa đúng rồi! Thử lại nhé'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1700));
    expect(find.text('Chưa đúng rồi! Thử lại nhé'), findsNothing);
    expect(brightStars(), 2);

    // The right pick: 2 stars, then the next question comes alone.
    await tester.tap(find.text('7'));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('Số nào bé nhất?', findRichText: true), findsNothing);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('Số nào bé nhất?', findRichText: true), findsOneWidget);

    // Right first time on the last question: the lesson ends by itself.
    await tester.tap(find.text('1'));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(LessonCompleteScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
  });
}
